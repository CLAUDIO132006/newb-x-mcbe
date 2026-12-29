// Pescadito: cielo propio
// timeOfDay: 0 = mediodia, 0.5 = medianoche
vec3 pezSunDir(float tod) {
  float a = 6.2831853*tod;
  return vec3(sin(a), cos(a), 0.0);
}
float pezDay(vec3 sun)  { return smoothstep(-0.25, 0.30, sun.y); }
float pezDusk(vec3 sun) { return 1.0 - smoothstep(0.05, 0.45, abs(sun.y)); }

vec3 pezSky(vec3 dir, vec3 sun, float rain) {
  float day = pezDay(sun);
  float dusk = pezDusk(sun);
  float h = 1.0 - clamp(dir.y, 0.0, 1.0);
  h = h*h*h;
  vec3 zenith  = mix(vec3(0.02,0.03,0.09), vec3(0.24,0.50,0.92), day);
  vec3 horizon = mix(vec3(0.06,0.09,0.18), vec3(1.00,0.86,0.66), day);
  zenith  = mix(zenith,  vec3(0.42,0.32,0.70), dusk);
  horizon = mix(horizon, vec3(1.00,0.48,0.68), dusk);
  vec3 col = mix(zenith, horizon, h);
  float g = max(dot(dir, sun), 0.0);
  g *= g; g *= g; g *= g;
  col += dusk*g*vec3(0.40,0.18,0.20);
  col += day*(1.0 - dusk)*g*vec3(0.70,0.46,0.16);
  return mix(col, vec3_splat(0.15 + 0.35*day), rain*0.85);
}
