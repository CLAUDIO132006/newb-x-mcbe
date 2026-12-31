$input a_color0, a_position, a_texcoord0, a_texcoord1
#ifdef INSTANCING
  $input i_data0, i_data1, i_data2, i_data3
#endif
$output v_color0, v_color1, v_fog, v_texcoord0, v_extra

#include <bgfx_shader.sh>
#include <pez/niebla.sh>

uniform vec4 RenderChunkFogAlpha;
uniform vec4 FogAndDistanceControl;
uniform vec4 ViewPositionAndTime;
uniform vec4 FogColor;
uniform vec4 TimeOfDay;
uniform vec4 CameraPosition;

void main() {
  #ifdef INSTANCING
    mat4 model = mtxFromCols(i_data0, i_data1, i_data2, i_data3);
  #else
    mat4 model = u_model[0];
  #endif
  vec3 worldPos = mul(model, vec4(a_position, 1.0)).xyz;

  #if !(defined(DEPTH_ONLY_OPAQUE) || defined(DEPTH_ONLY) || defined(INSTANCING))
    vec4 color = a_color0;
    #ifdef RENDER_AS_BILLBOARDS
      worldPos += vec3(0.5,0.5,0.5);
      vec3 toCam = normalize(ViewPositionAndTime.xyz - worldPos);
      vec3 side = normalize(vec3(-toCam.z, 0.0, toCam.x));
      worldPos -= (((toCam.zxy*side.yzx) - (toCam.yzx*side.zxy))*(a_color0.z - 0.5)) + (side*(a_color0.x - 0.5));
      color = vec4(1.0,1.0,1.0,1.0);
    #endif

    vec2 uv0 = 2.0*a_texcoord0.xy;
    uv0 = fract(uv0) + ((floor(uv0)-0.5)/16384.0);
    vec2 uv1 = fract(a_texcoord1.y*vec2(256.0, 4096.0));

    vec2 fc = FogAndDistanceControl.xy;
    bool under = fc.x == 0.0 && fc.y < 0.8;
    bool nether = fc.x < 0.14 && abs(fc.x - (0.029 + 0.09*fc.y*fc.y)) < 0.02;
    float day = nether ? 0.0 : nbDay(TimeOfDay.x);
    float t = ViewPositionAndTime.w;

    // luz: poca y fria; las antorchas son el unico calor
    float sky = uv1.y*uv1.y;
    float torch = uv1.x*uv1.x;
    vec3 amb = mix(vec3(0.075,0.095,0.16), vec3(0.62,0.54,0.47), day);
    vec3 base = nether ? vec3(0.34,0.20,0.18) : vec3(0.035,0.037,0.045);
    float flicker = 1.0 + 0.09*sin(t*9.0)*sin(t*5.3);
    vec3 light = mix(base, amb, sky);
    light += vec3(1.20,0.66,0.28)*(0.25*torch + 1.35*torch*torch*uv1.x)*flicker*(1.0 - 0.6*sky*day);

    // niebla
    vec3 rel = worldPos - ViewPositionAndTime.xyz;
    vec3 fogCol = nbAir(rel/max(length(rel), 0.001), TimeOfDay.x);
    float density = mix(0.165, 0.140, day);
    if (under) {
      fogCol = vec3(0.012,0.035,0.030)*(1.0 + 2.0*day);
      density = 0.11;
    } else if (nether) {
      fogCol = FogColor.rgb*0.6;
      density = 0.045;
    }
    float fog;
    if (under || nether) {
      fog = 1.0 - exp(-max(length(rel) - 3.0, 0.0)*density);
    } else {
      fog = nbFog(rel, worldPos + CameraPosition.xyz, CameraPosition.y, t, density);
    }
    fog = max(fog, smoothstep(0.75, 0.95, length(rel)/FogAndDistanceControl.z + RenderChunkFogAlpha.x));
    fog *= 1.0 - 0.35*torch*uv1.x; // la luz abre un poco la niebla

    #ifndef SEASONS
      color.rgb *= light;
    #endif
    v_color0 = color;
    v_color1 = a_color0;
    v_fog = vec4(fogCol, fog);
    v_texcoord0 = uv0;
    v_extra = vec4(light, smoothstep(0.80, 0.93, uv1.x));
  #endif

  gl_Position = mul(u_viewProj, vec4(worldPos, 1.0));
}
