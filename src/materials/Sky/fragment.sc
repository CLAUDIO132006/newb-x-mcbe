#ifndef INSTANCING
  $input v_worldPos, v_underwaterRainTimeDay
#endif

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/opcion.sh>
  #include <pez/sueno.sh>
  uniform vec4 FogColor;
  uniform vec4 CameraPosition;
#endif

void main() {
  #ifndef INSTANCING
    vec3 dir = normalize(v_worldPos);
    vec3 sun = pzSunDir(v_underwaterRainTimeDay.z);
    float t = v_underwaterRainTimeDay.w;
    float night = pzNight(sun);
    vec3 ro = mod(CameraPosition.xyz, vec3_splat(256.0));
    vec3 col;
    if (v_underwaterRainTimeDay.x < 0.5) {
      col = pzSky(dir, sun, v_underwaterRainTimeDay.y, t);
      if (night > 0.5) {
        col += pzMotes(ro, dir, 60.0, t, false)*night;
      }
    } else {
      col = pzSeaColor(night, 0.7) + pzMotes(ro, dir, 40.0, t, true)*0.8;
    }
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
