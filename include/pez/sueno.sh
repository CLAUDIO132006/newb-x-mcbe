// Newb x Sueno: cielo y colores propios
float pzHash(vec2 p) {
  vec3 q = fract(vec3(p.xyx)*vec3(0.1031, 0.1137, 0.0973));
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y)*q.z);
}
float pzNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f*f*(3.0 - 2.0*f);
  return mix(mix(pzHash(i), pzHash(i + vec2(1.0, 0.0)), f.x),
             mix(pzHash(i + vec2(0.0, 1.0)), pzHash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// tod: 0 = mediodia, 0.5 = medianoche
vec3 pzSunDir(float tod) { float a = 6.2831853*tod; return vec3(-sin(a), cos(a), 0.0); }
float pzNight(vec3 s) { return 1.0 - smoothstep(-0.28, 0.06, s.y); }
float pzGold(vec3 s)  { return 1.0 - smoothstep(0.15, 0.62, abs(s.y)); }
float pzDusk(vec3 s)  { return 1.0 - smoothstep(0.02, 0.22, abs(s.y)); }

// degradado base: azul de dia, coral y oro al amanecer/atardecer, magenta al anochecer, cobalto de noche
vec3 pzBase(vec3 d, vec3 sun, float rain) {
  float night = pzNight(sun);
  float gold = pzGold(sun);
  float dusk = pzDusk(sun);
  vec3 zen = mix(vec3(0.10,0.36,0.90), vec3(0.09,0.16,0.62), gold);
  vec3 mid = mix(vec3(0.32,0.62,0.98), vec3(0.36,0.34,0.80), gold);
  vec3 hor = mix(vec3(0.72,0.88,1.00), vec3(1.00,0.55,0.38), gold);
  zen = mix(zen, vec3(0.16,0.07,0.42), dusk);
  mid = mix(mid, vec3(0.62,0.20,0.60), dusk);
  hor = mix(hor, vec3(1.00,0.34,0.46), dusk);
  zen = mix(zen, vec3(0.012,0.018,0.085), night);
  mid = mix(mid, vec3(0.035,0.055,0.220), night);
  hor = mix(hor, vec3(0.085,0.120,0.340), night);
  float h = clamp(d.y, 0.0, 1.0);
  float a = 1.0 - h;
  a *= a; a *= a;
  vec3 col = mix(mid, hor, a);
  col = mix(col, zen, smoothstep(0.08, 0.80, h));
  float m = max(dot(d, sun), 0.0);
  m *= m; m *= m;
  col += (1.0 - night)*m*m*mix(vec3(0.20,0.18,0.10), vec3(0.55,0.28,0.06), gold);
  return mix(col, vec3_splat(mix(0.46, 0.05, night)), rain*0.85);
}

// estrellas: una sola consulta por capa
vec3 pzStars(vec3 c, float scale, float amount, float t) {
  vec3 p = c*scale;
  vec3 cell = floor(p);
  float h = pzHash(cell.xy + cell.z*17.31);
  if (h > amount) {
    return vec3(0.0, 0.0, 0.0);
  }
  vec3 f = p - cell - 0.5;
  float k = h/amount;
  float b = smoothstep(0.42, 0.05, length(f))*(0.35 + 1.4*k*k*k)*(0.8 + 0.2*sin(t*2.0 + k*40.0));
  vec3 tint = fract(k*13.1) > 0.9 ? vec3(1.30,0.35,0.40) : mix(vec3(0.55,0.72,1.20), vec3(1.15,0.90,0.75), fract(k*7.3));
  return tint*b;
}

// galaxia espiral sobre el plano que rodea a la luna
vec3 pzGalaxy(vec2 p, vec2 pos, float size, vec2 rot, float squash, float spin) {
  vec2 u = p - pos;
  vec2 q = vec2(u.x*rot.x + u.y*rot.y, (u.y*rot.x - u.x*rot.y)/squash)/size;
  float rr = dot(q, q);
  if (rr > 2.25) {
    return vec3(0.0, 0.0, 0.0);
  }
  float r = sqrt(rr);
  float a = atan2(q.y, q.x);
  float lr = log(r + 0.08);
  float tw = 2.0*a - 7.0*lr + spin;
  float grain = pzNoise(q*11.0 + vec2(spin, 0.0));
  float arm = 0.5 + 0.5*cos(tw + (grain - 0.5)*1.6);
  arm *= arm;
  float disc = smoothstep(1.15, 0.55, r);
  vec3 col = mix(vec3(1.00,0.42,0.85), vec3(0.55,0.22,0.95), smoothstep(0.25, 0.70, r));
  col = mix(col, vec3(0.10,0.30,0.95), smoothstep(0.55, 0.90, r));
  col *= (0.28 + 0.95*arm)*(0.6 + 0.8*grain)*disc*exp(-0.55*r);
  col *= 1.0 - 0.55*smoothstep(0.60, 0.95, pzNoise(q*4.0 + vec2(tw*0.6, 0.0)))*smoothstep(0.15, 0.40, r);
  vec2 s = vec2(r*24.0, (a - 3.5*lr)*22.0);
  if (pzHash(floor(s)) > 0.86) {
    col += vec3(0.80,0.85,1.00)*smoothstep(0.50, 0.10, length(fract(s) - 0.5))*smoothstep(1.45, 0.70, r)*(0.35 + arm)*1.4;
  }
  col += vec3(1.00,0.86,0.66)*(exp(-26.0*rr)*1.6 + exp(-6.0*rr)*0.35);
  return col;
}

// cinta morada con cuentas de estrellas
vec3 pzRibbon(float dist, float along) {
  if (abs(dist) > 0.06) {
    return vec3(0.0, 0.0, 0.0);
  }
  vec3 col = vec3(0.42,0.18,0.62)*exp(-dist*dist*2600.0)*(0.35 + 0.55*pzNoise(vec2(along*30.0, dist*60.0)));
  float c = floor(along*55.0);
  float k = pzHash(vec2(c, c*3.1));
  vec2 f = vec2(fract(along*55.0) - 0.5, dist*55.0 + (k - 0.5)*0.9);
  col += mix(vec3(0.45,0.60,1.30), vec3(1.30,0.55,0.60), fract(k*5.7))*smoothstep(0.34, 0.05, length(f))*(0.4 + k);
  return col;
}

// aurora: dos cortinas con columnas de luz
vec3 pzAurora(vec3 d, float t) {
  if (d.y < 0.04 || d.y > 0.85) {
    return vec3(0.0, 0.0, 0.0);
  }
  vec2 p = d.xz/(d.y + 0.30);
  vec3 sum = vec3(0.0, 0.0, 0.0);
  for (int i = 0; i < 2; i++) {
    float k = float(i);
    float wave = p.y*(1.0 + 0.3*k) + 1.6*pzNoise(vec2(p.x*0.8 + k*7.0 + t*0.02, t*0.015)) - 0.6 + 0.9*k;
    float line = max(1.0 - abs(wave)*1.7, 0.0);
    if (line > 0.0) {
      float rays = pzNoise(vec2(p.x*14.0 + t*0.25 + k*31.0, k*3.0));
      float height = smoothstep(0.04, 0.20, d.y)*smoothstep(0.85, 0.25 + 0.3*rays, d.y);
      vec3 col = mix(vec3(0.05,1.00,0.50), vec3(0.55,0.18,0.95), smoothstep(0.20, 0.55, d.y));
      sum += col*line*line*height*(0.25 + 1.1*rays*rays);
    }
  }
  return sum;
}

// nubes pintadas: luz coral/oro y sombra azul
vec3 pzClouds(vec3 col, vec3 d, vec3 sun, float rain, float t) {
  if (d.y <= 0.015) {
    return col;
  }
  vec2 p = d.xz*(1.35/(d.y + 0.14)) + vec2(t*0.006, t*0.002);
  float n = 0.56*pzNoise(p) + 0.29*pzNoise(p*2.3) + 0.15*pzNoise(p*5.1);
  float night = pzNight(sun);
  float cover = mix(mix(0.53, 0.74, night), 0.34, rain);
  float a = smoothstep(cover, cover + 0.15, n)*smoothstep(0.015, 0.16, d.y);
  if (a <= 0.0) {
    return col;
  }
  float lit = smoothstep(cover + 0.02, cover + 0.30, 0.56*pzNoise(p + sun.xz*0.35) + 0.44*n);
  float gold = pzGold(sun);
  vec3 top = mix(vec3(1.05,1.04,1.00), vec3(1.15,0.68,0.42), gold);
  vec3 shade = mix(vec3(0.55,0.68,0.92), vec3(0.36,0.30,0.68), gold);
  top = mix(top, vec3(0.20,0.27,0.55), night);
  shade = mix(shade, vec3(0.05,0.07,0.20), night);
  vec3 cloud = mix(top, shade, lit)*(1.0 - 0.45*rain);
  return mix(col, cloud, a*mix(0.95, 0.75, night));
}

#ifdef PZ_OCEANO
// oceano en el cielo: agua con luz, mantarrayas y medusas
float pzManta(vec2 q, float t) {
  float flap = 0.10*sin(t*1.3)*abs(q.x);
  float wing = abs(q.y + flap - 0.25*q.x*q.x) - 0.34*max(1.0 - abs(q.x), 0.0);
  float tail = max(abs(q.x) - 0.025, abs(q.y - 0.55) - 0.40);
  return min(max(wing, abs(q.x) - 1.0), tail);
}
vec3 pzOcean(vec3 col, vec3 d, vec3 sun, float t) {
  float day = 1.0 - pzNight(sun);
  float show = smoothstep(0.10, 0.45, d.y)*day;
  if (show <= 0.0) {
    return col;
  }
  vec2 p = d.xz/(d.y + 0.25);
  float w = pzNoise(p*3.0 + vec2(t*0.07, 0.0)) + pzNoise(p*5.0 - vec2(0.0, t*0.09));
  float caustic = max(1.0 - abs(w - 1.0)*4.0, 0.0);
  vec3 sea = mix(vec3(0.02,0.22,0.42), vec3(0.10,0.62,0.72), pzNoise(p*1.3 + t*0.02));
  sea += vec3(0.35,0.75,0.70)*caustic*caustic*0.55;
  col = mix(col, sea, show*0.90);
  for (int i = 0; i < 3; i++) {
    float k = float(i);
    vec2 c = vec2(1.4*sin(t*0.035 + k*2.1), 0.9*cos(t*0.028 + k*3.7));
    vec2 q = (p - c)/(0.34 + 0.08*k);
    if (dot(q, q) < 2.5) {
      float m = smoothstep(0.03, -0.03, pzManta(q, t + k*2.0));
      col = mix(col, vec3(0.02,0.09,0.17) + vec3(0.05,0.12,0.15)*(1.0 - abs(q.x)), m*show*0.9);
    }
    vec2 j = (p - vec2(-c.y*1.3, c.x*0.8 + 0.1*sin(t*0.5 + k)))/0.22;
    if (abs(j.x) < 1.2 && j.y > -1.2 && j.y < 2.6) {
      float bell = smoothstep(0.08, -0.08, length(j*vec2(1.0, 1.35)) - 0.9)*step(j.y, 0.15);
      float legs = step(0.15, j.y)*smoothstep(0.80, 1.0, cos(j.x*14.0 + sin(j.y*4.0 - t*2.0)))*smoothstep(2.6, 0.2, j.y)*step(abs(j.x), 0.8);
      vec3 glow = mix(vec3(0.95,0.35,0.85), vec3(0.40,0.75,1.00), fract(k*0.5));
      col = mix(col, glow, (bell*0.75 + legs*0.55)*show);
    }
  }
  return col;
}
#endif

// cielo completo (por pixel)
vec3 pzSky(vec3 d, vec3 sun, float rain, float t) {
  vec3 col = pzBase(d, sun, rain);
  float night = pzNight(sun)*(1.0 - rain);
  if (night > 0.0 && d.y > -0.05) {
    // el cielo estrellado gira con el tiempo
    vec3 c = vec3(dot(d, sun), dot(d, vec3(-sun.y, sun.x, 0.0)), d.z);
    vec3 s = pzStars(c, 55.0, 0.14, t)*0.8 + pzStars(c, 130.0, 0.22, t)*0.55 + pzStars(c, 22.0, 0.05, t)*1.2;
    if (c.x < -0.25) {
      // galaxias y cintas alrededor de la luna
      vec2 p = vec2(-c.z, c.y)/(-c.x);
      float fade = smoothstep(-0.25, -0.50, c.x);
      vec3 g = pzRibbon(p.y - (-0.215 + 0.055*sin(p.x*6.0 + 0.6) + 0.07*p.x), p.x);
      g += pzRibbon(p.x - (0.66 + 0.03*sin(p.y*8.0)), p.y);
      g += pzGalaxy(p, vec2( 0.60,-0.13), 0.290, vec2(0.523, 0.852), 0.50, 0.6);
      g += pzGalaxy(p, vec2( 0.16,-0.25), 0.125, vec2(0.955, 0.296), 0.85, 2.6);
      g += pzGalaxy(p, vec2( 0.32, 0.27), 0.130, vec2(0.969,-0.247), 0.60, 4.1);
      g += pzGalaxy(p, vec2(-0.34,-0.45), 0.150, vec2(0.993, 0.120), 0.42, 1.4);
      s += g*fade;
    }
    s = min(s, vec3_splat(0.75)) + (vec3_splat(1.0) - exp(-max(s - 0.75, vec3_splat(0.0))*2.2))*0.25;
    col += (s + pzAurora(d, t)*0.5)*night*smoothstep(-0.02, 0.12, d.y);
  }
  // sol y luna
  float sd = dot(d, sun);
  if (sd > 0.90) {
    float r = length(d - sun);
    col += smoothstep(-0.06, 0.02, sun.y)*(1.0 - rain)*(vec3(1.3,1.12,0.75)*smoothstep(0.052, 0.040, r) + vec3(0.45,0.28,0.10)*exp(-r*11.0));
  } else if (sd < -0.90) {
    float r = length(d + sun);
    float moon = smoothstep(0.044, 0.037, r);
    col = mix(col, vec3(1.15,0.90,0.66)*(0.82 + 0.25*pzNoise(d.xz*60.0)), moon*night);
    col += night*(vec3(0.30,0.12,0.36)*exp(-r*4.2) + vec3(0.55,0.28,0.22)*exp(-r*11.0));
  }
  #ifdef PZ_OCEANO
    col = pzOcean(col, d, sun, t);
  #endif
  return pzClouds(col, d, sun, rain, t);
}
