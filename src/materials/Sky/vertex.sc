#ifndef INSTANCING
  $input a_color0, a_position
  $output v_worldPos, v_underwaterRainTimeDay, v_w0, v_w1, v_m0, v_m1, v_o0, v_p0, v_s0, v_s1, v_u0, v_j0, v_j1, v_j2
#endif

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/opcion.sh>
  #include <pez/sueno.sh>
  uniform vec4 CameraPosition;
  uniform vec4 FogAndDistanceControl;
  uniform vec4 ViewPositionAndTime;
  uniform vec4 TimeOfDay;
#endif

void main() {
  #ifndef INSTANCING
    vec2 fc = FogAndDistanceControl.xy;
    float under = (fc.x == 0.0 && fc.y < 0.8) ? 1.0 : 0.0;
    float clearX = 0.5 + 20.0/FogAndDistanceControl.z;
    float rain = clamp((clearX - fc.x)/(clearX - 0.23), 0.0, 1.0)*(1.0 - under);
    v_underwaterRainTimeDay = vec4(under, rain, TimeOfDay.x, mod(ViewPositionAndTime.w, 3600.0));
    #ifdef PZ_OCEANO
      // los animales se mueven aqui: pocas veces por cuadro en vez de una vez por pixel
      vec3 cam = CameraPosition.xyz;
      float H = max(370.0 - cam.y, 150.0);
      float t = v_underwaterRainTimeDay.w;
      v_w0 = pzSwim(cam, H, t, vec2(150.0, 100.0), 0.4, 44.0, 170.0, 1.0);
      v_w1 = pzSwim(cam, H, t, vec2(600.0, 1200.0), 4.4, 41.0, 215.0, 4.0);
      v_m0 = pzSwim(cam, H, t, vec2(1250.0, 1050.0), 1.3, 39.0, 240.0, 5.0);
      v_m1 = pzSwim(cam, H, t, vec2(900.0, 200.0), 3.5, 36.0, 100.0, 7.0);
      v_o0 = pzSwim(cam, H, t, vec2(1100.0, 900.0), 0.9, 62.0, 120.0, 8.0);
      v_p0 = pzSwim(cam, H, t, vec2(450.0, 1250.0), 2.0, 77.0, 90.0, 9.0);
      v_s0 = pzSwim(cam, H, t, vec2(1300.0, 1300.0), 3.9, 49.0, 130.0, 10.5);
      v_s1 = pzSwim(cam, H, t, vec2(100.0, 1300.0), 5.9, 49.0, 70.0, 11.0);
      v_u0 = pzSwim(cam, H, t, vec2(700.0, 600.0), 1.8, 23.0, 75.0, 12.0);
      v_j0 = pzDrift(cam, H, t, vec2(330.0, 250.0), 0.7, 200.0, 0.3);
      v_j1 = pzDrift(cam, H, t, vec2(1000.0, 600.0), 2.9, 150.0, 1.7);
      v_j2 = pzDrift(cam, H, t, vec2(850.0, 1100.0), 4.1, 120.0, 3.1);
    #else
      v_w0 = vec4_splat(0.0);
      v_w1 = vec4_splat(0.0);
      v_m0 = vec4_splat(0.0);
      v_m1 = vec4_splat(0.0);
      v_o0 = vec4_splat(0.0);
      v_p0 = vec4_splat(0.0);
      v_s0 = vec4_splat(0.0);
      v_s1 = vec4_splat(0.0);
      v_u0 = vec4_splat(0.0);
      v_j0 = vec3_splat(0.0);
      v_j1 = vec3_splat(0.0);
      v_j2 = vec3_splat(0.0);
    #endif
    vec4 pos = vec4(a_position.xzy, 1.0);
    pos.xy = 2.0*clamp(pos.xy, -0.5, 0.5);
    v_worldPos = mul(u_invViewProj, pos).xyz;
    gl_Position = pos;
  #else
    gl_Position = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
