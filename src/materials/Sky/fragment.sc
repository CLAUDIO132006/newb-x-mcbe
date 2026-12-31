#ifndef INSTANCING
  $input v_worldPos, v_underwaterRainTimeDay
#endif

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/opcion.sh>
  #include <pez/sueno.sh>
  uniform vec4 FogColor;
#endif

void main() {
  #ifndef INSTANCING
    vec3 col = FogColor.rgb;
    if (v_underwaterRainTimeDay.x < 0.5) {
      col = pzSky(normalize(v_worldPos), pzSunDir(v_underwaterRainTimeDay.z), v_underwaterRainTimeDay.y, v_underwaterRainTimeDay.w);
    }
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
