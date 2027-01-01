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
  zen = mix(zen, vec3(0.001,0.012,0.157), night);
  mid = mix(mid, vec3(0.001,0.042,0.285), night);
  hor = mix(hor, vec3(0.034,0.093,0.374), night);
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

// nubes pintadas: luz coral/oro y sombra azul
vec3 pzClouds(vec3 col, vec3 d, vec3 sun, float rain, float t) {
  if (d.y <= 0.015 || pzNight(sun)*(1.0 - rain) > 0.95) {
    return col;
  }
  vec2 p = d.xz*(1.35/(d.y + 0.14)) + vec2(t*0.006, t*0.002);
  float night = pzNight(sun);
  float cover = mix(mix(0.53, 0.74, night), 0.34, rain);
  float n = 0.56*pzNoise(p) + 0.29*pzNoise(p*2.3);
  if (n + 0.15 <= cover) {
    return col;
  }
  n += 0.15*pzNoise(p*5.1);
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
// oceano en el cielo (skyocean.glsl del shader Java, simplificado para celular)

// luz enfocada por las olas (lightWeb del original, 3 vueltas en vez de 4). Se repite cada 1
float pzWeb(vec2 uv, float t) {
  vec2 p = mod(uv*6.2831853, 6.2831853) - 250.0;
  vec2 i = p;
  float c = 0.75;
  for (int n = 0; n < 3; n++) {
    float tt = t*(1.0 - 3.5/float(n + 1));
    i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));
    c += 1.0/length(vec2(p.x/(sin(i.x + tt)/0.005), p.y/(cos(i.y + tt)/0.005)));
  }
  c = 1.17 - pow(c/3.0, 1.4);
  return min(pow(abs(c), 8.0), 2.5);
}

// oleaje visto desde abajo: trenes de olas que se empujan unos a otros (5 de los 12 originales)
vec2 pzSkyWaves(vec2 p, float t, float way) {
  vec2 g = vec2(0.0, 0.0);
  float len = 560.0;
  float w = 1.0;
  float a = 0.7;
  for (int i = 0; i < 5; i++) {
    vec2 d = vec2(cos(a), sin(a));
    float k = 6.2831853/len;
    float x = dot(d, p)*k + t*sqrt(k)*3.2 + a*5.0;
    float e = exp(sin(x) - 1.0);
    float dx = e*cos(x);
    p -= d*dx*len*0.085*w;
    g += d*dx*w*clamp(len/(way*0.022) - 0.4, 0.0, 1.0);
    a += 2.39996;
    len *= 0.64;
    w *= 0.90;
  }
  return g*0.36;
}

float pzOval(vec2 p, vec2 r) { return (length(p/r) - 1.0)*min(r.x, r.y); }
// aleta en flecha: x hacia delante, z hacia un lado (ya en valor absoluto)
float pzFin(vec2 p, float span, float chord, float sweep) {
  float s = clamp(p.y/span, 0.0, 1.0);
  return max(abs(p.x + sweep*s*p.y) - chord*(1.0 - 0.8*s*s)*0.5, abs(p.y - span*0.5) - span*0.5);
}

// silueta vista desde abajo, largo 1. kind: 0 ballena, 1 mantarraya, 2 tortuga, 3 delfin, 4 orca, 5 tiburon
float pzShape(vec2 q, int kind, float ph) {
  if (kind == 1) {
    float z = abs(q.y)*(1.0 + 0.16*sin(ph));
    float w = clamp(z/0.56, 0.0, 1.0);
    float c = 0.24*pow(1.0 - w, 0.75) + 0.004;
    float d = max(abs(q.x - 0.12 + 0.30*w*w) - c, z - 0.56);
    d = min(d, max(abs(q.y - 0.02*sin(ph)*q.x) - 0.006, abs(q.x + 0.33) - 0.22));
    return min(d, pzOval(vec2(q.x - 0.37, abs(q.y) - 0.068), vec2(0.065, 0.016)));
  }
  if (kind == 2) {
    float z = abs(q.y);
    float d = min(pzOval(q + vec2(0.03, 0.0), vec2(0.29, 0.225)), pzOval(q - vec2(0.33, 0.0), vec2(0.085, 0.055)));
    float flap = 0.55 + 0.35*sin(ph);
    d = min(d, pzFin(vec2(q.x - 0.15, z - 0.12), 0.36, 0.15, flap));
    return min(d, pzFin(vec2(q.x + 0.24, z - 0.09), 0.17, 0.11, 0.9));
  }
  // ballena, orca, delfin, tiburon
  float u = clamp(0.5 - q.x, 0.0, 1.0);
  q.y -= 0.045*sin(ph - u*2.6)*u*u;
  float z = abs(q.y);
  float girth = kind == 0 ? 0.125 : (kind == 4 ? 0.115 : (kind == 3 ? 0.090 : 0.080));
  float r = girth*sqrt(max(sin(3.1415927*pow(u, 0.75)), 0.0)) + 0.012*step(u, 0.95);
  float d = max(z - r, abs(q.x) - 0.5);
  float finLen = kind == 0 ? 0.29 : (kind == 5 ? 0.19 : 0.13);
  d = min(d, pzFin(vec2(q.x - 0.18, z - girth*0.5), finLen, 0.095, kind == 0 ? 0.50 : 0.80));
  float tail = kind == 5 ? 0.06 : 0.17;
  return min(d, pzFin(vec2(q.x + 0.43, z), tail, 0.10, 0.70));
}

// un animal que nada en linea recta con vaiven (como swim() del original). Vueltas enteras por hora: sin saltos
vec3 pzAnimal(vec3 col, vec3 sea, vec3 d, vec3 cam, float H, float t, vec2 start, float head, float speed, float y, float len, int kind, float seed) {
  vec2 f = vec2(cos(head), sin(head));
  vec2 s = vec2(-f.y, f.x);
  float a = t*0.0017453*(20.0 + mod(seed*7.0, 25.0)) + seed;
  vec2 at = start + f*(speed*0.5555556*t) + s*(150.0*sin(a));
  at = mod(at - cam.xz + 1000.0, 2000.0) - 1000.0;
  float h = H + y + 55.0*sin(a*2.0 + seed);
  float tp = h/d.y;
  vec2 q = d.xz*tp - at;
  if (dot(q, q) > len*len*0.40) {
    return col;
  }
  f = normalize(f + s*(0.5*cos(a)));
  vec2 m = vec2(dot(q, f), dot(q, vec2(-f.y, f.x)))/len;
  float stroke = kind == 0 ? 0.9 : (kind == 1 ? 0.65 : (kind == 2 ? 1.3 : 3.0));
  float sd = pzShape(m, kind, t*stroke + seed);
  float px = 0.0025*tp/(len*max(d.y, 0.25));
  float cover = smoothstep(px, -px, sd)*smoothstep(990.0, 800.0, length(at));
  if (cover <= 0.0) {
    return col;
  }
  float n = pzNoise(m*22.0 + seed);
  vec3 skin = mix(vec3(0.05,0.11,0.17), vec3(0.22,0.33,0.40), n);
  if (kind == 0) {
    skin = mix(skin, vec3(0.42,0.52,0.56), smoothstep(0.55, 0.75, pzNoise(m*9.0 + 3.0))*smoothstep(-0.15, 0.25, m.x));
    skin *= 1.0 - 0.30*smoothstep(0.3, 0.9, cos(m.y*150.0))*step(0.05, m.x)*step(abs(m.y), 0.08);
  } else if (kind == 1) {
    skin = mix(vec3(0.42,0.56,0.62), vec3(0.10,0.17,0.25), smoothstep(0.40, 0.85, n*0.6 + abs(m.y)*0.9));
  } else if (kind == 2) {
    skin = mix(vec3(0.22,0.27,0.14), vec3(0.08,0.09,0.05), smoothstep(0.40, 0.60, pzNoise(m*13.0)));
  } else if (kind == 4) {
    float white = max(smoothstep(1.15, 0.75, length(vec2(m.x - 0.08, m.y)/vec2(0.26, 0.045))), smoothstep(1.15, 0.75, length(vec2(m.x - 0.33, abs(m.y) - 0.060)/vec2(0.055, 0.025))));
    skin = mix(vec3(0.01,0.02,0.035), vec3(0.62,0.72,0.75), white);
  } else if (kind == 3 || kind == 5) {
    skin = mix(skin, vec3(0.40,0.52,0.58), 0.45*smoothstep(0.06, 0.0, abs(m.y)));
  }
  // cuanto mas lejos, mas se tine del color del agua
  float water = 0.18 + 0.50*(1.0 - exp(-(tp - H/d.y*0.6)/900.0));
  return mix(col, mix(skin, sea, clamp(water, 0.0, 0.80)), cover);
}

// medusa de cristal: campana que late, cuatro aros, brazos y tentaculos con luz que baja
vec3 pzJelly(vec3 col, vec3 d, vec3 cam, float H, float t, vec2 start, float head, float y, float len, vec3 top, vec3 low, float seed) {
  vec2 f = vec2(cos(head), sin(head));
  float a = t*0.0017453*(25.0 + mod(seed*7.0, 20.0)) + seed;
  vec2 at = start + f*(2.7777778*t) + vec2(-f.y, f.x)*(90.0*sin(a));
  at = mod(at - cam.xz + 1000.0, 2000.0) - 1000.0;
  vec3 c = vec3(at.x, H + y + 60.0*sin(a*2.0), at.y);
  float dist = length(c);
  vec3 cd = c/dist;
  float size = len/dist;
  vec3 diff = d - cd;
  if (dot(diff, diff) > size*size*0.9) {
    return col;
  }
  vec3 ref = vec3(0.0, 0.958, 0.287);
  vec3 up = normalize(ref - cd*dot(ref, cd));
  vec2 q = vec2(dot(diff, cross(up, cd)), dot(diff, up))/size;
  float ph = t*(0.95 + 0.1*fract(seed)) + seed;
  float beat = 0.5 + 0.5*sin(ph);
  beat *= beat;
  float R = 0.27*(1.0 - 0.18*beat);
  float Hb = 0.23*(1.0 + 0.16*beat);
  vec2 b = vec2(q.x, q.y - 0.18);
  float hem = -0.030 - 0.012*cos(b.x/R*18.0);
  float px = max(0.0022/size, 0.004);
  float e = pzOval(b, vec2(R, Hb));
  float dome = smoothstep(px, -px, max(e, hem - b.y));
  float rim = smoothstep(0.018 + px, 0.0, abs(max(e, hem - b.y)));
  float ribs = 0.5 + 0.5*cos(asin(clamp(b.x/R, -1.0, 1.0))*14.0);
  // cuatro aros en cruz
  vec2 r1 = vec2(abs(b.x) - 0.062, b.y - 0.085);
  vec2 r2 = vec2(b.x, abs(b.y - 0.085) - 0.050);
  float ring = smoothstep(0.010 + px, 0.0, min(abs(length(r1*vec2(1.0, 1.3)) - 0.031), abs(length(r2*vec2(1.0, 1.3)) - 0.031)))*dome;
  float down = clamp((0.16 - q.y)/0.68, 0.0, 1.0);
  float sway = 0.070*sin(ph*0.5 + down*4.0 + seed)*down;
  float x = b.x - sway;
  float run = 0.5 + 0.5*sin(down*16.0 - ph*2.0);
  run = run*run*run;
  float arms = 0.0;
  float strings = 0.0;
  if (q.y < 0.16 && down < 1.0) {
    float w = 0.085*(1.0 - 0.75*down) + 0.018*sin(q.y*70.0 + ph)*(1.0 - down);
    arms = smoothstep(w + px, w*0.4, abs(x - 0.02*sin(ph - down*5.0)))*step(down, 0.80)*(1.0 - down*0.7);
    float spread = R*0.96*(1.0 - 0.42*down*down);
    float k = x/max(spread, 0.02);
    if (abs(k) < 1.06) {
      float line_ = abs(fract(k*4.0 + 0.25*sin(down*9.0 - ph)) - 0.5)*spread*0.25;
      strings = smoothstep(max(0.0065, px), 0.0, line_)*(1.0 - 0.7*down);
    }
  }
  float gone = smoothstep(990.0, 800.0, length(at));
  vec3 glow = top*(dome*(0.30 + 0.35*ribs*smoothstep(0.2, 0.9, length(b/vec2(R, Hb)))) + rim*0.75)
            + mix(top, vec3(1.0,0.92,0.80), 0.55)*ring*0.95
            + mix(top, low, down)*(arms*(0.55 + 0.6*run) + strings*(0.55 + 0.9*run));
  float body = clamp(dome*0.45 + rim*0.4 + ring + arms*0.55 + strings*0.6, 0.0, 0.85)*gone;
  return col*(1.0 - body) + glow*gone;
}

// banco de peces girando en circulo
vec3 pzSchool(vec3 col, vec3 sea, vec3 d, vec3 cam, float H, float t, vec2 start, float y, float R) {
  vec2 at = mod(start + vec2(2.2222222, 0.0)*t - cam.xz + 1000.0, 2000.0) - 1000.0;
  float tp = (H + y)/d.y;
  vec2 q = d.xz*tp - at;
  float r = length(q);
  if (r > R*1.25 || r < R*0.35) {
    return col;
  }
  float lane = floor((r/R - 0.35)*5.5);
  float a = atan2(q.y, q.x)*3.8197186 + t*(0.20 + 0.03*lane) + lane*0.37;
  vec2 cell = vec2(a - floor(a) - 0.5, (r/R - 0.35)*5.5 - lane - 0.5);
  float h = pzHash(vec2(mod(floor(a), 24.0), lane));
  cell.y += (h - 0.5)*0.5 + 0.08*sin(t*8.0 + h*30.0)*(0.5 - cell.x);
  float fish = smoothstep(0.16, 0.06, length(cell*vec2(0.45, 1.0)))*step(0.25, h)*smoothstep(990.0, 800.0, length(at));
  float flash = pow(0.5 + 0.5*sin(t*0.9 + h*40.0), 6.0);
  return mix(col, sea*0.55 + vec3(0.55,0.85,0.90)*(0.15 + flash), fish*0.85);
}

vec3 pzOcean(vec3 air, vec3 cam, vec3 d, vec3 sun, float rain, float t) {
  float cover = smoothstep(0.055, 0.26, d.y)*(1.0 - smoothstep(0.15, 0.85, pzNight(sun)));
  if (cover <= 0.001) {
    return air;
  }
  float night = pzNight(sun);
  float gold = pzGold(sun);
  vec3 bright = mix(vec3(0.07,0.62,0.78), vec3(0.34,0.44,0.62), gold);
  vec3 deep = mix(vec3(0.004,0.135,0.38), vec3(0.06,0.09,0.26), gold);
  vec3 sunCol = mix(vec3(0.95,1.00,0.92), vec3(1.10,0.62,0.28), gold);
  bright = mix(bright, vec3_splat(0.34), rain*0.7)*(1.0 - 0.75*night);
  deep = mix(deep, vec3_splat(0.13), rain*0.7)*(1.0 - 0.75*night);
  sunCol *= (1.0 - rain)*(1.0 - night);

  float H = max(370.0 - cam.y, 150.0);
  float t0 = H/d.y;
  vec2 p0 = cam.xz + d.xz*t0;
  vec2 g = pzSkyWaves(p0, t, t0);
  vec3 d1 = normalize(d + vec3(g.x, 0.0, g.y)*0.20);
  d1 = normalize(vec3(d1.x, max(d1.y, 0.10), d1.z));
  float mu = clamp(dot(d1, sun), 0.0, 1.0);
  float mu0 = clamp(dot(d, sun), 0.0, 1.0);

  // la superficie vista desde abajo: ventana de luz arriba, espejo oscuro hacia los lados
  vec2 bent = p0 + d1.xz*(820.0/d1.y);
  bent += 190.0*vec2(pzNoise(bent/430.0 + t*0.03), pzNoise(bent/430.0 + 17.0 - t*0.03));
  float web = pzWeb(bent/1500.0, t*0.20);
  float folds = pzNoise(bent/330.0 + t*0.04);
  float window_ = smoothstep(0.62, 1.12, d1.y + (folds - 0.5)*0.9 + 0.08*web);
  vec3 col = mix(deep, bright, 0.08 + 0.92*window_*(0.40 + 0.60*folds)) + bright*web*(0.10 + 0.55*window_);
  col *= 0.78 + 0.44*clamp(0.5 + g.x*1.6 + g.y*1.1, 0.0, 1.0);
  float m2 = mu*mu;
  float m14 = m2*m2*m2*m2*m2*m2*m2;
  float m42 = m14*m14*m14;
  col += sunCol*(m14*0.40*(0.25 + web) + m42*0.75 + pow(mu, 260.0)*2.2);

  // velos de luz turquesa a la deriva
  vec2 pm = p0 + d.xz*(330.0/d.y) + t*5.0;
  float veil = smoothstep(0.80, 1.0, 1.0 - abs(pzNoise(pm/520.0 + g*0.6)*2.0 - 1.0));
  col += bright*veil*0.09*exp(-330.0/(d.y*1700.0));

  vec3 sea = mix(deep, bright, 0.25 + 0.45*window_);
  col = pzSchool(col, sea, d, cam, H, t, vec2(260.0, 300.0), 90.0, 120.0);
  col = pzSchool(col, sea, d, cam, H, t, vec2(1300.0, 1450.0), 170.0, 95.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(150.0, 100.0), 0.4, 30.0, 170.0, 270.0, 0, 1.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(210.0, 195.0), 0.4, 30.0, 140.0, 115.0, 0, 1.4);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(1250.0, 420.0), 2.6, 27.0, 240.0, 235.0, 0, 2.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(600.0, 1500.0), 4.4, 29.0, 190.0, 210.0, 0, 4.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(1750.0, 1050.0), 1.3, 27.0, 220.0, 350.0, 1, 5.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(350.0, 900.0), 5.5, 27.0, 160.0, 280.0, 1, 6.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(900.0, 200.0), 3.5, 25.0, 100.0, 125.0, 1, 7.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(1100.0, 900.0), 0.9, 43.0, 120.0, 150.0, 4, 8.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(1010.0, 830.0), 0.9, 43.0, 145.0, 125.0, 4, 8.3);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(450.0, 1750.0), 2.0, 54.0, 90.0, 82.0, 3, 9.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(390.0, 1700.0), 2.0, 54.0, 105.0, 74.0, 3, 9.2);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(455.0, 1665.0), 2.0, 54.0, 75.0, 68.0, 3, 9.4);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(1500.0, 1700.0), 3.9, 34.0, 130.0, 115.0, 5, 10.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(100.0, 1300.0), 5.9, 34.0, 60.0, 95.0, 5, 11.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(700.0, 600.0), 1.8, 16.0, 70.0, 75.0, 2, 12.0);
  col = pzAnimal(col, sea, d, cam, H, t, vec2(1600.0, 250.0), 4.9, 16.0, 110.0, 66.0, 2, 13.0);
  col = pzJelly(col, d, cam, H, t, vec2(330.0, 250.0), 0.7, 200.0, 360.0, vec3(1.00,0.16,0.52), vec3(0.52,0.20,1.00), 0.3);
  col = pzJelly(col, d, cam, H, t, vec2(1500.0, 600.0), 2.9, 150.0, 260.0, vec3(0.10,0.72,1.00), vec3(0.62,0.25,1.00), 1.7);
  col = pzJelly(col, d, cam, H, t, vec2(850.0, 1250.0), 4.1, 120.0, 190.0, vec3(1.00,0.42,0.08), vec3(1.00,0.12,0.42), 3.1);
  col = pzJelly(col, d, cam, H, t, vec2(1850.0, 1600.0), 5.3, 260.0, 340.0, vec3(0.50,0.18,1.00), vec3(0.10,0.70,1.00), 4.6);
  col = pzJelly(col, d, cam, H, t, vec2(200.0, 1600.0), 1.9, 180.0, 240.0, vec3(0.12,1.00,0.56), vec3(0.10,0.50,1.00), 5.9);

  // rayos de sol que salen de la zona del sol
  vec3 sx = normalize(cross(vec3(0.0, 0.0, 1.0), sun));
  vec2 ang = normalize(vec2(d.z, dot(d, sx)) + 0.00001);
  float ray = pzNoise(ang*6.0 + t*0.25)*pzNoise(ang*13.0 - t*0.18);
  col += mix(bright, sunCol, 0.45*mu0*mu0)*smoothstep(0.22, 0.65, ray)*(0.05 + 0.34*mu0*mu0*mu0*mu0)*(1.0 - rain)*(1.0 - night);

  // reflejo de abajo: aire claro hacia el horizonte y manchas de tierra verde rizadas
  float up = clamp(d.y + dot(g, normalize(d.xz + 0.00001))*0.35, 0.0, 1.0);
  float f1 = 1.0 - up;
  float fres = clamp(0.02 + 0.55*f1*f1*f1*f1*f1, 0.0, 1.0);
  col = mix(col, vec3(0.06,0.16,0.24)*(1.0 - 0.7*night) + air*0.25, fres);
  vec2 pl = p0 + g*420.0;
  float land = pzNoise(pl/420.0);
  float curl = smoothstep(-1.2, 0.9, sin(dot(g, vec2(9.0, 7.0)) + land*11.0));
  vec3 ground = mix(vec3(0.03,0.30,0.14), vec3(0.17,0.32,0.11), pzNoise(pl/130.0))*(1.0 - 0.75*night);
  col = mix(col, ground, smoothstep(0.62, 0.80, land)*curl*0.40*smoothstep(0.15, 0.45, d.y));
  // destellos en las ondas
  vec3 gn = normalize(vec3(g.x, 0.22, g.y));
  float glint = pow(clamp(dot(gn, normalize(vec3(sun.x, 0.5, sun.z) + d*0.2)), 0.0, 1.0), 24.0);
  col += (sunCol*0.5 + bright*0.5)*glint*0.14*exp(-t0/1500.0);

  return mix(air, col, cover);
}
#endif

// brillo de peces y champinacas (formulas de bioglow.glsl). mark = transparencia marcada en la textura
vec3 pzLiving(float mark, vec3 c, vec4 g) {
  bool fish = mark > 0.978 && mark < 0.983;
  bool shroom = mark > 0.967 && mark < 0.971;
  if (!fish && !shroom) {
    return vec3(0.0, 0.0, 0.0);
  }
  float hi = max(c.r, max(c.g, c.b));
  float sat = smoothstep(0.25, 0.65, (hi - min(c.r, min(c.g, c.b)))/max(hi, 0.02));
  vec3 rb = 0.5 + 0.5*cos(6.2831853*(vec3(0.0, 0.67, 0.33) + (fish ? g.x : g.y)));
  vec3 tint = mix(rb*rb, c/max(hi, 0.02), sat*(fish ? 0.35 : 0.90));
  float power = fish ? 1.5 : mix(1.7, 0.55, sat);
  return tint*((fish ? 0.20 : 0.12) + 1.1*hi*hi)*g.z*power*(fish ? 2.2 : 1.3)*g.w;
}

// agua: pendiente de las olas originales (6 capas). Numeros enteros para que no haya cortes entre chunks
vec2 pzWaveSlope(vec2 pos, float t, int layers) {
  vec2 p = pos*0.3926991;
  p += vec2(sin(2.0*p.y + t*0.11), sin(3.0*p.x - t*0.09))*0.35;
  vec2 k[6];
  k[0] = vec2( 1.0,  1.0);
  k[1] = vec2( 0.0,  1.0);
  k[2] = vec2(-2.0,  1.0);
  k[3] = vec2(-4.0, -1.0);
  k[4] = vec2(-3.0, -6.0);
  k[5] = vec2( 5.0,-10.0);
  vec2 g = vec2(0.0, 0.0);
  float a = 0.050;
  for (int i = 0; i < 4; i++) {
    if (i >= layers) {
      break;
    }
    float ph = dot(p, k[i]) + t*(0.9 + 0.30*float(i));
    float s = sin(ph);
    g -= k[i]*0.3926991*a*cos(ph)*s/sqrt(s*s + 0.02);
    a *= 0.56;
  }
  return g;
}

// destellos de colores pastel (nacar)
vec3 pzGlitter(vec2 p, float dist, float t) {
  float size = 0.1666667*exp2(floor(log2(max(dist/10.0, 1.0))));
  vec2 q = p/size;
  q.x += sin(q.y*0.7 + t)*0.3;
  vec2 c = floor(q);
  float h = pzHash(c + 7.0);
  if (h > 0.45) {
    return vec3(0.0, 0.0, 0.0);
  }
  vec2 r = vec2(pzHash(c + 3.1), pzHash(c.yx + 11.7));
  float tw = max(sin(t*(1.2 + 2.4*r.x) + r.y*18.85), 0.0);
  tw *= tw; tw *= tw; tw *= tw; tw *= tw;
  float d = length(q - c - 0.3 - r.yx*0.4);
  vec3 hue = 0.62 + 0.38*cos(6.2831853*(r.x*1.7 + r.y + vec3(0.0, 0.33, 0.60)));
  return hue*tw*smoothstep(0.28, 0.03, d);
}

// estrellitas de sol del mediodia sobre el mar
float pzSunSparks(vec2 p, vec3 pp, float t) {
  float dist = length(pp);
  float slant = clamp(abs(pp.y)/dist, 0.08, 1.0);
  vec2 away = pp.xz/max(length(pp.xz), 0.001);
  float r0 = max(dist, 3.0)*0.0026;
  float size = exp2(floor(log2(max(r0*5.0/slant, 0.5))));
  vec2 q = p/size;
  vec2 c = floor(q);
  float h = pzHash(c + 13.0);
  if (h > 0.45) {
    return 0.0;
  }
  vec2 r = vec2(pzHash(c.yx + 5.0), pzHash(c + 57.0));
  float tw = max(sin(t*(0.8 + 1.7*r.y) + r.x*44.0), 0.0);
  tw *= tw; tw *= tw; tw *= tw;
  vec2 d = (q - c - 0.15 - 0.7*r)*size;
  d = abs(vec2(dot(d, vec2(-away.y, away.x)), dot(d, away)*slant))/(r0*(0.45 + 0.9*r.y*r.y));
  float star = exp(-dot(d, d)*2.2)*1.5 + smoothstep(0.55, 0.9, r.y)*(exp(-d.x*0.75 - d.y*5.0) + exp(-d.y*0.75 - d.x*5.0))*0.8;
  return star*tw*smoothstep(0.5, 0.36, max(abs(fract(q.x) - 0.5), abs(fract(q.y) - 0.5)));
}

// color del mar visto desde dentro (terreno y cielo usan el mismo)
vec3 pzSeaColor(float night, float sky) {
  vec3 day = mix(vec3(0.02,0.16,0.36), vec3(0.03,0.42,0.55), sky);
  vec3 dark = mix(vec3(0.004,0.035,0.060), vec3(0.008,0.085,0.125), sky);
  return mix(day, dark, night);
}

// luces que flotan y pasan frente a la pantalla (floatingLights y plankton del shader Java)
vec3 pzMotes(vec3 ro, vec3 dir, float maxDist, float t, bool sea) {
  vec3 sum = vec3(0.0, 0.0, 0.0);
  float s = 1.6;
  for (int i = 0; i < 4; i++) {
    if (i == 3 && !sea) {
      break;
    }
    float k = float(i);
    float size = 1.2 + s*0.20;
    vec3 drift = vec3(sin(t*0.13 + k), t*0.05, cos(t*0.11 + k*2.0))*0.4;
    vec3 cell = floor((ro + dir*s + drift)/size);
    float h = pzHash(cell.xy + cell.z*17.31 + k*19.0);
    if (h < 0.24) {
      vec3 o = vec3(pzHash(cell.xz + 1.7), pzHash(cell.yz + 4.9), pzHash(cell.xy + 8.3))*0.5 + 0.25;
      vec3 c = (cell + o)*size - drift - ro;
      float along = dot(c, dir);
      if (along > 0.4 && along < maxDist) {
        float d = length(c - dir*along)/along;
        float r = (0.0022 + 0.0060*(o.x - 0.25)*2.0)*(1.0 + 2.2/along);
        float disc = smoothstep(r, r*0.55, d)*0.55 + exp(-d*d/(r*r)*1.2)*0.5;
        float tw = 0.5 + 0.5*sin(t*(0.5 + 1.2*o.y) + o.z*50.0);
        float hue = fract(h*53.0);
        vec3 col = sea ? mix(vec3(0.10,1.00,0.62), vec3(0.45,0.95,1.00), hue)*1.4
                       : 0.55 + 0.45*cos(6.2831853*(vec3(0.0, 0.33, 0.67) + hue));
        sum += col*disc*tw*smoothstep(0.4, 2.0, along);
      }
    }
    s *= 1.75;
  }
  return sum;
}

// cielo completo (por pixel)
vec3 pzSky(vec3 d, vec3 sun, float rain, float t, vec3 cam) {
  vec3 col = pzBase(d, sun, rain);
  float night = pzNight(sun)*(1.0 - rain);
  if (night > 0.0 && d.y > -0.05) {
    // galaxias y luna van en una imagen ya calculada (material SunMoon); aqui solo estrellas tenues
    vec3 c = vec3(dot(d, sun), dot(d, vec3(-sun.y, sun.x, 0.0)), d.z);
    col += pzStars(c, 110.0, 0.12, t)*0.55*night*smoothstep(-0.02, 0.12, d.y);
  }
  // sol y luna
  float sd = dot(d, sun);
  if (sd > 0.90) {
    float r = length(d - sun);
    col += smoothstep(-0.06, 0.02, sun.y)*(1.0 - rain)*(vec3(1.3,1.12,0.75)*smoothstep(0.052, 0.040, r) + vec3(0.45,0.28,0.10)*exp(-r*11.0));
  } else if (sd < -0.90) {
    float r = length(d + sun);
    float up = smoothstep(-0.05, 0.05, -sun.y)*(1.0 - rain);
    float moon = smoothstep(0.034, 0.029, r);
    if (moon > 0.0) {
      float maria = smoothstep(0.38, 0.62, pzNoise(vec2(dot(d, vec3(-sun.y, sun.x, 0.0)), d.z)*63.0 + 7.3));
      col = mix(col, mix(vec3(0.98,0.74,0.34), vec3(1.00,0.90,0.58), maria), moon*up);
    }
    col += vec3(0.05,0.08,0.17)*exp(-r*r*40.0)*up;
  }
  #ifdef PZ_OCEANO
    // las nubes quedan debajo del oceano: solo se ven en la franja de aire junto al horizonte
    return pzOcean(pzClouds(col, d, sun, rain, t), cam, d, sun, rain, t);
  #else
    return pzClouds(col, d, sun, rain, t);
  #endif
}
