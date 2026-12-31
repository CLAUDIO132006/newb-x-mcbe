#ifndef INSTANCING
  $input v_worldPos, v_underwaterRainTimeDay
#endif

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/niebla.sh>
#endif

void main() {
  #ifndef INSTANCING
    float tod = v_underwaterRainTimeDay.z;
    vec3 dir = normalize(v_worldPos);
    vec3 col = nbAir(dir, tod)*(1.0 - 0.28*smoothstep(0.10, 0.90, dir.y));

    // sol en rombo con resplandor
    vec3 sun = nbSun(tod);
    if (dot(dir, sun) > 0.0) {
      float r = abs(dir.z) + abs(dot(dir.xy, vec2(-sun.y, sun.x)));
      float show = smoothstep(-0.20, 0.05, sun.y);
      vec3 disc = mix(vec3(1.00,0.93,0.70), vec3(1.00,0.80,0.45), 1.0 - nbDay(tod));
      col += show*vec3(0.85,0.55,0.22)*exp(-max(r - 0.11, 0.0)*11.0)*0.65;
      col = mix(col, disc + vec3(0.06,0.04,0.0), show*smoothstep(0.125, 0.108, r));
    }
    col = mix(col, vec3(0.012,0.035,0.030)*(1.0 + 2.0*nbDay(tod)), v_underwaterRainTimeDay.x);
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
