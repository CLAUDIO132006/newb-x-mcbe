$input a_color0, a_position, a_texcoord0, a_texcoord1
#ifdef INSTANCING
  $input i_data0, i_data1, i_data2, i_data3
#endif
$output v_color0, v_color1, v_fog, v_refl, v_texcoord0, v_lightmapUV, v_position, v_extra

#include <bgfx_shader.sh>
#include <pez/cielo.sh>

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

    // formato de coordenadas del juego
    vec2 uv0 = 2.0*a_texcoord0.xy;
    uv0 = fract(uv0) + ((floor(uv0)-0.5)/16384.0);
    vec2 uv1 = fract(a_texcoord1.y*vec2(256.0, 4096.0));

    // hojas que se mecen apenas
    float leaf = 0.0;
    #if defined(ALPHA_TEST) && !defined(RENDER_AS_BILLBOARDS)
      vec3 bp = fract(a_position);
      bool tinted = a_color0.r != a_color0.g || a_color0.g != a_color0.b;
      if (tinted && bp.x + bp.y + bp.z < 0.001) {
        leaf = 1.0;
        vec3 g = worldPos + CameraPosition.xyz;
        float w = sin(ViewPositionAndTime.w*1.7 + g.x*0.8 + g.z*1.1 + g.y*0.6);
        worldPos.xz += vec2(0.028, 0.022)*w*uv1.y;
      }
    #endif

    vec3 modelCam = ViewPositionAndTime.xyz - worldPos;
    float dist = length(modelCam);
    vec3 toEye = modelCam/dist;

    vec2 fc = FogAndDistanceControl.xy;
    bool under = fc.x == 0.0 && fc.y < 0.8;
    bool nether = fc.x < 0.14 && abs(fc.x - (0.029 + 0.09*fc.y*fc.y)) < 0.02;
    float clearX = 0.5 + 20.0/FogAndDistanceControl.z;
    float rain = (under || nether) ? 0.0 : clamp((clearX - fc.x)/(clearX - 0.23), 0.0, 1.0);

    vec3 sun = pezSunDir(TimeOfDay.x);
    float day = nether ? 0.0 : pezDay(sun);
    float dusk = nether ? 0.0 : pezDusk(sun);

    // luz: cielo + antorchas
    float sky = uv1.y*uv1.y;
    float torch = uv1.x*uv1.x;
    vec3 amb = mix(vec3(0.19,0.26,0.50), vec3(0.64,0.69,0.84), day);
    amb = mix(amb, vec3(1.12,0.76,0.76), dusk);
    amb *= 1.0 - 0.35*rain;
    vec3 base = nether ? vec3(0.62,0.48,0.44) : vec3(0.16,0.16,0.19);
    vec3 light = mix(base, amb, sky);
    // antorchas y bloques de luz: borde naranja, centro dorado, leve parpadeo
    float tm = ViewPositionAndTime.w;
    float flicker = 1.0 + 0.035*sin(tm*7.0)*sin(tm*4.3);
    vec3 torchCol = mix(vec3(1.15,0.46,0.14), vec3(1.45,1.00,0.56), torch);
    light += torchCol*(torch + 0.6*torch*torch*torch)*flicker*(1.0 - 0.75*sky*day);

    // rayos de sol simulados (amanecer y atardecer)
    vec3 gPos = worldPos + CameraPosition.xyz;
    float q = gPos.x*sun.y - gPos.y*sun.x;
    float ray = 0.5 + 0.3*sin(q*0.55 + gPos.z*0.35) + 0.2*sin(q*1.25 - gPos.z*0.60);
    float facing = 0.45 + 0.55*max(dot(-toEye, sun), 0.0);
    // mas intenso a lo lejos y mirando al sol, como polvo en el aire
    float air = 0.45 + 0.55*smoothstep(3.0, 40.0, dist);
    float toSun = max(dot(-toEye, sun), 0.0);
    ray = (smoothstep(0.35, 0.95, ray)*facing + 0.45*toSun*toSun*toSun)*air*max(dusk, 0.85*day)*sky*(1.0 - rain);

    // sol directo: solo donde llega casi toda la luz del cielo
    float direct = smoothstep(0.68, 0.96, uv1.y)*max(day, nether ? 0.0 : 0.7*(1.0 - day))*(1.0 - rain)*(under ? 0.0 : 1.0);

    // luz del sol a traves de las hojas
    float through = max(dot(-toEye, sun), 0.0);
    light += vec3(0.30,0.26,0.08)*leaf*through*through*day*sky*(1.0 - rain);

    // imitacion de luz por ventanas: zonas interiores cercanas a una abertura
    float opening = smoothstep(0.50, 0.82, uv1.y)*(1.0 - smoothstep(0.90, 0.96, uv1.y));
    direct += 0.45*opening*day*(1.0 - rain)*((under || nether) ? 0.0 : 1.0);

    // niebla
    float fade = smoothstep(fc.x, fc.y, dist/FogAndDistanceControl.z + RenderChunkFogAlpha.x);
    vec3 fogCol = (under || nether) ? FogColor.rgb : pezSky(vec3(-toEye.x, 0.0, -toEye.z), sun, rain);

    // bajo el agua (por fuera no cambia nada)
    bool swamp = FogColor.g > FogColor.b*1.05;
    if (under) {
      // poca luz del cielo = mas hondo = mas oscuro y azul
      vec3 deep = swamp ? vec3(0.03,0.12,0.05) : vec3(0.01,0.06,0.20);
      vec3 shallow = swamp ? vec3(0.16,0.38,0.18) : vec3(0.12,0.48,0.68);
      fogCol = mix(deep, shallow, sky)*(0.35 + 0.65*day);
      fade *= swamp ? 1.0 : mix(0.90, 0.55, sky);
    }

    // agua: solo reflejo del cielo, textura vanilla y sin olas
    float water = 0.0;
    vec4 refl = vec4(0.0,0.0,0.0,0.0);
    #if defined(TRANSPARENT) && !(defined(SEASONS) || defined(RENDER_AS_BILLBOARDS))
      if (a_color0.b > 0.3 && a_color0.a < 0.95) {
        water = 1.0;
        float f = 1.0 - clamp(abs(toEye.y), 0.0, 1.0);
        f = 0.12 + 0.68*f*f*f;
        refl = vec4(pezSky(vec3(-toEye.x, abs(toEye.y), -toEye.z), sun, rain), f*sky);
        color.a = mix(color.a, 1.0, 0.5*f);
      }
    #endif

    #ifndef SEASONS
      // esquinas mas profundas (solo bloques sin tinte, nunca el agua)
      bool plain = abs(a_color0.r - a_color0.g) + abs(a_color0.g - a_color0.b) < 0.001;
      if (plain && water < 0.5) {
        color.rgb *= mix(1.0, a_color0.g, 0.35);
      }
      color.rgb *= light;
      if (under) {
        color.rgb *= swamp ? mix(vec3(0.55,0.78,0.52), vec3(0.78,1.04,0.70), sky)
                           : mix(vec3(0.48,0.66,0.98), vec3(0.94,1.04,1.10), sky);
      }
    #endif

    // cuanto se ven los rayos sobre arboles y paredes (no en cuevas ni bajo el agua)
    if (water < 0.5) {
      float open = (under || nether) ? 0.0 : smoothstep(0.30, 0.80, uv1.y);
      refl = vec4(open*smoothstep(2.0, 14.0, dist)*max(day, dusk), mod(ViewPositionAndTime.w*0.02, 64.0), rain, 0.0);
    }

    v_color0 = color;
    v_color1 = a_color0;
    v_fog = vec4(fogCol, fade);
    v_refl = refl;
    v_texcoord0 = uv0;
    v_lightmapUV = nether ? vec2(0.0, 0.0) : sun.xy;
    v_position = worldPos;
    #ifdef SEASONS
      v_extra = vec4(light, ray);
      v_color0.r = direct;
    #else
      v_extra = vec4(water, direct, smoothstep(0.80, 0.93, uv1.x), ray);
    #endif
  #endif

  gl_Position = mul(u_viewProj, vec4(worldPos, 1.0));
}
