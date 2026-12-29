#ifndef INSTANCING
  $input a_color0, a_position
  $output v_worldPos, v_underwaterRainTimeDay
#endif

#include <bgfx_shader.sh>

#ifndef INSTANCING
  uniform vec4 FogColor;
  uniform vec4 FogAndDistanceControl;
  uniform vec4 TimeOfDay;
  uniform vec4 ViewPositionAndTime;
#endif

void main() {
  #ifndef INSTANCING
    vec2 fc = FogAndDistanceControl.xy;
    float under = (fc.x == 0.0 && fc.y < 0.8) ? 1.0 : 0.0;
    float clearX = 0.5 + 20.0/FogAndDistanceControl.z;
    float rain = clamp((clearX - fc.x)/(clearX - 0.23), 0.0, 1.0)*(1.0 - under);
    v_underwaterRainTimeDay = vec4(under, rain, TimeOfDay.x, mod(ViewPositionAndTime.w*0.02, 64.0));

    vec4 pos = vec4(a_position.xzy, 1.0);
    pos.xy = 2.0*clamp(pos.xy, -0.5, 0.5);
    v_worldPos = mul(u_invViewProj, pos).xyz;
    gl_Position = pos;
  #else
    gl_Position = vec4(0.0, 0.0, 0.0, 0.0);
  #endif
}
