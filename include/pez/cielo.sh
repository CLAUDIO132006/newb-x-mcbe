// Pescadito: cielo propio
// timeOfDay: 0 = mediodia, 0.5 = medianoche
vec3 pezSunDir(float tod) {
  float a = 6.2831853*tod;
  return vec3(-sin(a), cos(a), 0.0);
}
float pezDay(vec3 sun)  { return smoothstep(-0.25, 0.30, sun.y); }
float pezDusk(vec3 sun) { return 1.0 - smoothstep(0.05, 0.45, abs(sun.y)); }

vec3 pezSky(vec3 dir, vec3 sun, float rain) {
  float day = pezDay(sun);
  float dusk = pezDusk(sun);
  float h = 1.0 - clamp(dir.y, 0.0, 1.0);
  h = h*h*h;
  vec3 zenith  = mix(vec3(0.01,0.02,0.08), vec3(0.24,0.50,0.92), day);
  vec3 horizon = mix(vec3(0.05,0.10,0.24), vec3(1.00,0.80,0.52), day);
  zenith  = mix(zenith,  vec3(0.42,0.32,0.70), dusk);
  horizon = mix(horizon, vec3(1.00,0.48,0.68), dusk);
  vec3 col = mix(zenith, horizon, h);
  float g = max(dot(dir, sun), 0.0);
  g *= g; g *= g; g *= g;
  col += dusk*g*vec3(0.40,0.18,0.20);
  col += day*(1.0 - dusk)*g*vec3(0.28,0.18,0.06);
  float m = max(dot(dir, -sun), 0.0);
  m *= m; m *= m; m *= m; m *= m;
  col += (1.0 - day)*m*vec3(0.16,0.22,0.40);
  return mix(col, vec3_splat(0.15 + 0.35*day), rain*0.85);
}

// noche: aurora suave y estrella fugaz
vec3 pezNight(vec3 dir, vec3 sun, float rain, float t) {
  float night = (1.0 - pezDay(sun))*(1.0 - rain);
  if (night <= 0.0 || dir.y <= 0.0) {
    return vec3(0.0, 0.0, 0.0);
  }
  vec2 p = dir.xz/(dir.y + 0.35);
  float wave = p.y*2.2 + 0.7*sin(p.x*2.0 + t*2.0*0.19635) + 0.3*sin(p.x*5.0 - t*3.0*0.19635);
  float band = max(0.0, 1.0 - 2.5*abs(sin(wave)));
  band *= band*smoothstep(0.08, 0.45, dir.y)*smoothstep(1.6, 0.2, abs(p.y + 0.6));
  vec3 col = mix(vec3(0.05,0.55,0.35), vec3(0.30,0.12,0.60), clamp(dir.y*1.6, 0.0, 1.0))*band*0.55;

  float k = fract(t*0.5);
  vec2 q = p - vec2(1.2 - 2.0*k, 0.9 - 0.8*k);
  float along = dot(q, vec2(0.93, 0.37));
  float across = dot(q, vec2(-0.37, 0.93));
  float star = smoothstep(0.008, 0.0, abs(across))*smoothstep(0.30, 0.0, along)*step(0.0, along);
  col += vec3(0.9,0.95,1.0)*star*smoothstep(0.0, 0.1, k)*smoothstep(0.45, 0.25, k);
  return col*night;
}

// rayos que salen del sol; los bloques los tapan porque van en el cielo
vec3 pezRays(vec3 dir, vec3 sun, float rain, float drift) {
  float d = dot(dir, sun);
  float show = smoothstep(-0.10, 0.10, sun.y)*(1.0 - rain);
  if (d <= 0.6 || show <= 0.0) {  // lejos del sol no se calcula nada
    return vec3(0.0, 0.0, 0.0);
  }
  float a = atan2(dot(dir.xy, vec2(-sun.y, sun.x)), dir.z);
  float r = (0.60 + 0.40*sin(a*7.0 + drift*0.19635))*(0.60 + 0.40*sin(a*17.0 - drift*0.3927));
  float d2 = d*d;
  float d8 = d2*d2;
  d8 *= d8;
  float fall = d8*d2;
  vec3 tint = mix(vec3(1.00,0.80,0.45), vec3(1.00,0.48,0.40), pezDusk(sun));
  return tint*show*fall*(0.03 + 0.34*r*r*r);
}
