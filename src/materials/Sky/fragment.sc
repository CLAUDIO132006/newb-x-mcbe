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
    float up = normalize(v_worldPos).y;
    vec3 col = nbColor(tod)*(1.0 - 0.40*smoothstep(0.08, 0.90, up));
    col = mix(col, vec3(0.012,0.035,0.030)*(1.0 + 2.0*nbDay(tod)), v_underwaterRainTimeDay.x);
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
