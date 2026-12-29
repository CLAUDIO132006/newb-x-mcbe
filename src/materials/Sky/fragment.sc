#ifndef INSTANCING
  $input v_worldPos, v_underwaterRainTimeDay
#endif

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/cielo.sh>
  uniform vec4 FogColor;
#endif

void main() {
  #ifndef INSTANCING
    vec3 col = pezSky(normalize(v_worldPos), pezSunDir(v_underwaterRainTimeDay.z), v_underwaterRainTimeDay.y);
    col = mix(col, FogColor.rgb, v_underwaterRainTimeDay.x);
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
