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
  vec3 horizon = mix(vec3(0.05,0.10,0.24), vec3(1.00,0.86,0.66), day);
  zenith  = mix(zenith,  vec3(0.42,0.32,0.70), dusk);
  horizon = mix(horizon, vec3(1.00,0.48,0.68), dusk);
  vec3 col = mix(zenith, horizon, h);
  float g = max(dot(dir, sun), 0.0);
  g *= g; g *= g; g *= g;
  col += dusk*g*vec3(0.40,0.18,0.20);
  col += day*(1.0 - dusk)*g*vec3(0.70,0.46,0.16);
  float m = max(dot(dir, -sun), 0.0);
  m *= m; m *= m; m *= m; m *= m;
  col += (1.0 - day)*m*vec3(0.16,0.22,0.40);
  return mix(col, vec3_splat(0.15 + 0.35*day), rain*0.85);
}

// nubes: ruido de 2 capas, se repite cada 64 para no perder precision
float pezHash(vec2 p) {
  p = mod(p, vec2(64.0, 64.0));
  return fract(sin(dot(p, vec2(12.9898, 78.233)))*43758.5453);
}
float pezNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f*f*(3.0 - 2.0*f);
  return mix(mix(pezHash(i), pezHash(i + vec2(1.0, 0.0)), f.x),
             mix(pezHash(i + vec2(0.0, 1.0)), pezHash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 pezClouds(vec3 col, vec3 dir, vec3 sun, float rain, float drift) {
  if (dir.y <= 0.02) {
    return col;
  }
  vec2 p = dir.xz*(2.2/(dir.y + 0.18)) + vec2(drift, 0.0);
  float n = 0.67*pezNoise(p) + 0.33*pezNoise(p*3.0);
  float a = smoothstep(0.48, 0.78, n)*smoothstep(0.02, 0.22, dir.y);
  float day = pezDay(sun);
  vec3 tone = mix(vec3(0.10,0.12,0.20), vec3(1.05,1.00,0.93), day);
  tone = mix(tone, vec3(1.05,0.62,0.66), pezDusk(sun));
  tone *= 1.0 - 0.45*rain;
  // volumen: el lado que mira al sol queda mas claro
  float n2 = pezNoise(p + sun.xy*0.55);
  tone *= 1.0 - 0.34*smoothstep(0.35, 0.80, n2);
  return mix(col, tone, a*0.92);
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
