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
    vec3 dir = normalize(v_worldPos);
    vec3 sun = pezSunDir(v_underwaterRainTimeDay.z);
    vec3 col = pezSky(dir, sun, v_underwaterRainTimeDay.y);
    col += pezNight(dir, sun, v_underwaterRainTimeDay.y, v_underwaterRainTimeDay.w);
    col = pezClouds(col, dir, sun, v_underwaterRainTimeDay.y, v_underwaterRainTimeDay.w);
    col = mix(col, FogColor.rgb, v_underwaterRainTimeDay.x);
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
