#ifndef INSTANCING
$input v_texcoord0, v_posTime
#endif

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/sueno.sh>
  SAMPLER2D_AUTOREG(s_SkyTexture);
#endif

void main() {
  #ifndef INSTANCING
    vec3 d = normalize(v_posTime.xyz);
    float t = mod(v_posTime.w, 3600.0);
    float u = atan2(d.z, d.x);
    // cambia de esmeralda a dorado
    float k = 0.5 + 0.5*sin(t*0.05);
    vec3 base = mix(vec3(0.01,0.20,0.30), vec3(0.28,0.14,0.06), k);
    vec3 glow = mix(vec3(0.30,0.85,1.00), vec3(1.00,0.72,0.28), k);
    float bend = u + 0.35*d.y*d.y + 0.08*sin(d.y*5.0 + u*3.0);
    float a = 0.5 + 0.5*sin(bend*23.0 + 2.0*sin(bend*5.0));
    float b = 0.5 + 0.5*sin(bend*57.0 - d.y*2.0 + t*0.4);
    a *= a; a *= a;
    vec3 col = base*(1.0 - 0.6*abs(d.y)) + glow*(a*0.55 + a*b*b*0.45)*(0.55 + 0.45*pzNoise(vec2(bend*9.0, d.y*6.0 + t*0.35)));
    vec2 p = vec2(bend*28.647890, d.y*90.0 + t*(3.0 + 2.0*k));
    vec2 cell = floor(p);
    float h = pzHash(cell);
    if (h > 0.90) {
      col += vec3(0.85,0.90,1.0)*smoothstep(0.45, 0.05, length(p - cell - 0.5))*(h - 0.90)*12.0;
    }
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
