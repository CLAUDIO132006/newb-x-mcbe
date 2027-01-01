$input v_dir

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/opcion.sh>
  #include <pez/sueno.sh>
  uniform vec4 TimeOfDay;
  uniform vec4 SunMoonColor;
  SAMPLER2D_AUTOREG(s_SunMoonTexture);
#endif

void main() {
  #ifdef PZ_OCEANO
    discard; // con el oceano no hay galaxias
  #endif
  #ifndef INSTANCING
    vec3 d = normalize(v_dir);
    float show = pzNight(pzSunDir(TimeOfDay.x))*smoothstep(0.09, 0.24, d.y)*SunMoonColor.a;
    if (show <= 0.0) {
      discard;
    }
    // imagen fija: el centro es el punto mas alto del cielo, distancia = angulo
    float th = acos(clamp(d.y, -1.0, 1.0));
    vec2 uv = vec2_splat(0.5) + d.xz*(0.5*th/1.48353)/max(length(d.xz), 0.00001);
    gl_FragColor = vec4(texture2DLod(s_SunMoonTexture, uv, 0.0).rgb*show, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
