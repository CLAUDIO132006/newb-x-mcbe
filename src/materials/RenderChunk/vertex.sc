$input a_color0, a_position, a_texcoord0, a_texcoord1
#ifdef INSTANCING
  $input i_data0, i_data1, i_data2, i_data3
#endif
$output v_color0, v_color1, v_fog, v_refl, v_texcoord0, v_lightmapUV, v_position, v_extra

#include <bgfx_shader.sh>
#include <pez/sueno.sh>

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
    float t = mod(ViewPositionAndTime.w, 3600.0);
    vec3 wp = worldPos + mod(CameraPosition.xyz, vec3_splat(256.0));

    // viento en hojas
    #if defined(ALPHA_TEST) && !defined(RENDER_AS_BILLBOARDS)
      vec3 bp = fract(a_position);
      bool tinted = a_color0.r != a_color0.g || a_color0.g != a_color0.b;
      if (tinted && bp.x + bp.y + bp.z < 0.001) {
        worldPos.xz += vec2(0.030, 0.024)*sin(t*1.6 + wp.x*0.8 + wp.z*1.1 + wp.y*0.6)*uv1.y;
      }
    #endif

    vec3 rel = worldPos - ViewPositionAndTime.xyz;
    float dist = length(rel);
    vec3 dir = rel/max(dist, 0.001);

    vec2 fc = FogAndDistanceControl.xy;
    bool under = fc.x == 0.0 && fc.y < 0.8;
    bool nether = fc.x < 0.14 && abs(fc.x - (0.029 + 0.09*fc.y*fc.y)) < 0.02;
    float clearX = 0.5 + 20.0/FogAndDistanceControl.z;
    float rain = (under || nether) ? 0.0 : clamp((clearX - fc.x)/(clearX - 0.23), 0.0, 1.0);

    vec3 sun = pzSunDir(TimeOfDay.x);
    float night = nether ? 0.0 : pzNight(sun);
    float gold = pzGold(sun);

    // luz: ambiente con sombras azules + lamparas calidas
    float sky = uv1.y*uv1.y;
    float torch = uv1.x*uv1.x;
    vec3 amb = mix(vec3(0.66,0.74,0.92), vec3(0.56,0.52,0.82), gold);
    amb = mix(amb, vec3(0.16,0.24,0.52), night)*(1.0 - 0.3*rain);
    #if !defined(TRANSPARENT) && !defined(RENDER_AS_BILLBOARDS)
      // pasto y hojas mas oscuros de noche para que resalten las flores
      float tint = max(a_color0.r, max(a_color0.g, a_color0.b)) - min(a_color0.r, min(a_color0.g, a_color0.b));
      if (tint > 0.03 && !under) {
        amb *= 1.0 - 0.55*night;
      }
    #endif
    vec3 base = nether ? vec3(0.42,0.22,0.20) : vec3(0.10,0.11,0.16);
    vec3 light = mix(base, amb, sky);
    float flicker = 1.0 + 0.04*sin(t*7.0)*sin(t*4.3);
    light += mix(vec3(1.15,0.46,0.16), vec3(1.40,1.00,0.58), torch)*(torch + 0.6*torch*torch*torch)*flicker*(1.0 - 0.7*sky*(1.0 - night));
    float direct = smoothstep(0.72, 0.95, uv1.y)*(1.0 - rain)*((under || nether) ? 0.0 : 1.0);

    // niebla: aire claro hasta el horizonte
    float fade = smoothstep(fc.x, fc.y, dist/FogAndDistanceControl.z + RenderChunkFogAlpha.x);
    vec3 fogCol = FogColor.rgb;
    if (under) {
      fogCol = mix(vec3(0.01,0.07,0.16), vec3(0.04,0.40,0.52), sky)*(1.0 - 0.7*night);
    } else if (!nether) {
      fogCol = pzBase(normalize(vec3(dir.x, 0.02, dir.z)), sun, rain);
    }

    // agua turquesa que refleja el cielo
    float water = 0.0;
    vec4 refl = vec4(wp, 0.0);
    vec4 info = a_color0;
    #if defined(TRANSPARENT) && !(defined(SEASONS) || defined(RENDER_AS_BILLBOARDS))
      if (a_color0.b > 0.3 && a_color0.a < 0.95) {
        water = 1.0;
        color.rgb = mix(color.rgb, vec3(0.08,0.66,0.72), 0.45);
        float f = 1.0 - clamp(abs(dir.y), 0.0, 1.0);
        f = 0.14 + 0.66*f*f*f;
        // el reflejo se calcula por pixel: posicion en el chunk y luz del cielo
        refl = vec4(a_position, under ? 0.0 : sky);
        info = vec4(rain, 0.0, 0.0, 0.0);
        color.a = mix(color.a, 1.0, 0.5*f);
      }
    #endif

    #ifndef SEASONS
      color.rgb *= light;
    #endif
    v_color0 = color;
    v_color1 = info;
    v_fog = vec4(fogCol, fade);
    v_refl = refl;
    v_texcoord0 = uv0;
    // noche y lugar (1 = bajo el agua, 2 = nether)
    v_lightmapUV = vec2(night, under ? 1.0 : (nether ? 2.0 : 0.0));
    v_position = rel;
    #ifdef SEASONS
      v_extra = vec4(light, direct);
    #else
      v_extra = vec4(water, direct, smoothstep(0.80, 0.93, uv1.x), t);
    #endif
  #endif

  gl_Position = mul(u_viewProj, vec4(worldPos, 1.0));
}
