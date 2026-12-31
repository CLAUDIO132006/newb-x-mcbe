$input v_dir

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/sueno.sh>
  uniform vec4 TimeOfDay;
  uniform vec4 SunMoonColor;
  SAMPLER2D_AUTOREG(s_SunMoonTexture);
#endif

void main() {
  #ifndef INSTANCING
    vec3 d = normalize(v_dir);
    vec3 sun = pzSunDir(TimeOfDay.x);
    float night = pzNight(sun);
    float show = smoothstep(-0.02, 0.10, d.y)*SunMoonColor.a;
    if (night*show <= 0.0 && sun.y > 0.05) {
      discard;
    }
    // imagen del cielo: la luna en el centro, distancia = angulo
    vec2 q = vec2(dot(d, vec3(-sun.y, sun.x, 0.0)), d.z);
    float th = acos(clamp(-dot(d, sun), -1.0, 1.0));
    vec2 uv = vec2_splat(0.5) + q*(0.5*th/1.48353)/max(length(q), 0.00001);
    // suavizado propio para que las galaxias no se vean en cuadritos
    vec2 p = uv*2048.0 - 0.5;
    vec2 i = floor(p);
    vec2 f = p - i;
    vec3 a = mix(texture2DLod(s_SunMoonTexture, (i + vec2(0.5, 0.5))/2048.0, 0.0).rgb,
                 texture2DLod(s_SunMoonTexture, (i + vec2(1.5, 0.5))/2048.0, 0.0).rgb, f.x);
    vec3 b = mix(texture2DLod(s_SunMoonTexture, (i + vec2(0.5, 1.5))/2048.0, 0.0).rgb,
                 texture2DLod(s_SunMoonTexture, (i + vec2(1.5, 1.5))/2048.0, 0.0).rgb, f.x);
    vec3 col = th < 1.48 ? mix(a, b, f.y)*night : vec3(0.0, 0.0, 0.0);
    // luna dorada con manchas y un resplandor suave
    float up = smoothstep(-0.05, 0.05, -sun.y);
    float moon = smoothstep(0.030, 0.028, th);
    if (moon > 0.0) {
      float maria = smoothstep(0.38, 0.62, pzNoise(q*63.0 + 7.3));
      col = mix(col, mix(vec3(0.98,0.74,0.34), vec3(1.00,0.90,0.58), maria), moon*up);
    }
    col += vec3(0.05,0.08,0.17)*exp(-th*th*40.0)*up;
    gl_FragColor = vec4(col*show, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
