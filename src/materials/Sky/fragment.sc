#ifndef INSTANCING
  $input v_worldPos, v_underwaterRainTimeDay, v_w0, v_w1, v_m0, v_m1, v_o0, v_p0, v_s0, v_s1, v_u0, v_j0, v_j1, v_j2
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
      #ifdef PZ_OCEANO
        col = pzSky(dir, sun, v_underwaterRainTimeDay.y, t, CameraPosition.xyz, v_w0, v_w1, v_m0, v_m1, v_o0, v_p0, v_s0, v_s1, v_u0, v_j0, v_j1, v_j2);
      #else
        col = pzSky(dir, sun, v_underwaterRainTimeDay.y, t, CameraPosition.xyz);
      #endif
    } else {
      col = pzSeaColor(night, 0.7) + pzMotes(ro, dir, 40.0, t, true)*0.8;
    }
    gl_FragColor = vec4(col, 1.0);
  #else
    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
