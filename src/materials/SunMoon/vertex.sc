$input a_position, a_texcoord0
$output v_dir

#include <bgfx_shader.sh>

#ifndef INSTANCING
  #include <pez/sueno.sh>
  uniform vec4 TimeOfDay;
#endif

void main() {
  #ifndef INSTANCING
    // el cuadro de la luna se usa como cupula fija sobre el cielo; el del sol no se usa
    vec2 pos = mul(u_model[0], vec4(0.0, 0.0, 0.0, 1.0)).xy;
    vec3 sun = pzSunDir(TimeOfDay.x);
    bool isSun = dot(sun.xy, pos) > 0.0;
    vec2 q = 12.0*sign(a_position.xz);
    vec3 p = 4.0*vec3(q.x, 1.0, q.y);
    v_dir = p;
    gl_Position = isSun ? vec4(0.0, 0.0, 0.0, 0.0) : mul(u_viewProj, vec4(p, 1.0));
  #else
    v_dir = vec3(0.0, 0.0, 0.0);
    gl_Position = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
