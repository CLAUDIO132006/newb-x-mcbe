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

// ---- figuras 3D de los animales: copiadas de skyocean.glsl ----
float pzFinShape(vec3 p, float span, float chord, float sweep, float thick) {      // p: x forward, y through the fin, z along it
    float s = clamp(p.z / span, 0.0, 1.0);
    float c = chord * (1.0 - 0.80 * s * s) * 0.5;
    vec3 q = vec3(abs(p.x + sweep * pow(s, 1.4) * span) - c, abs(p.y) - thick * (1.0 - 0.75 * s), abs(p.z - span * 0.5) - span * 0.5);
    return (length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0)) * 0.75;
}
float pzBlend(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float pzLimb(vec3 p, vec3 a, vec3 b, float r) { vec3 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) - r; }

// Distance to an animal of length 1 that looks along +x, with y up. ph: phase of its stroke.
float pzAnimalShape(vec3 p, int kind, float ph) {
    if (kind == 4) {                                                             // manta ray: beating wings
        float z = abs(p.z), w = clamp(z / 0.56, 0.0, 1.0);
        p.y -= 0.17 * w * w * sin(ph - w * 1.5) + 0.03 * sin(ph + 0.6);
        float c = 0.24 * pow(1.0 - w, 0.75) + 0.004;
        vec3 q = vec3(abs(p.x - 0.12 + 0.30 * w * w) - c, abs(p.y) - 0.050 * pow(1.0 - w, 1.3) - 0.003, z - 0.56);
        float d = (length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0)) * 0.6;
        d = pzBlend(d, pzLimb(p, vec3(-0.10, 0.0, 0.0), vec3(-0.50, 0.01, 0.02 * sin(ph)), 0.007), 0.03);
        return pzBlend(d, pzLimb(vec3(p.x, p.y, z), vec3(0.32, 0.0, 0.075), vec3(0.42, -0.02, 0.060), 0.013), 0.04);
    }
    if (kind == 5) {                                                             // turtle
        vec3 e = vec3(0.29, 0.105, 0.225);
        vec3 s = p - vec3(-0.03, 0.0, 0.0);
        s.y *= s.y < 0.0 ? 1.8 : 1.0;
        float d = (length(s / e) - 1.0) * 0.105;
        d = pzBlend(d, pzLimb(p, vec3(0.22, 0.0, 0.0), vec3(0.37, 0.015, 0.0), 0.050), 0.04);
        float flap = sin(ph), z = abs(p.z);
        vec3 a = vec3(p.x - 0.17, p.y + 0.02 - flap * 0.45 * max(z - 0.13, 0.0), z - 0.12);
        d = min(d, pzFinShape(a, 0.36, 0.15, 0.55 + 0.25 * cos(ph), 0.017));
        return min(d, pzFinShape(vec3(p.x + 0.25, p.y + 0.02, z - 0.08), 0.15, 0.12, 0.9, 0.014));
    }
    //                       humpback                      orca                          dolphin                       shark
    vec4 body = kind == 0 ? vec4(0.105, 0.36, 0.80, 0.02) : kind == 1 ? vec4(0.105, 0.40, 0.72, 0.13) : kind == 2 ? vec4(0.085, 0.38, 0.75, 0.085) : vec4(0.084, 0.37, 0.98, 0.120);      // girth, widest at, bluntness, dorsal fin
    vec4 fins = kind == 0 ? vec4(0.29, 0.085, 0.45, 0.17) : kind == 1 ? vec4(0.135, 0.095, 0.40, 0.14) : kind == 2 ? vec4(0.120, 0.065, 0.80, 0.125) : vec4(0.185, 0.090, 0.75, 0.17);   // chest fins: length, width, sweep; tail
    float u = 0.5 - p.x, farU = clamp(u, 0.0, 1.05);
    float bend = pow(farU, 1.7) * sin(ph - farU * 2.6);
    if (kind == 3) p.z -= 0.075 * bend; else p.y -= (kind == 2 ? 0.080 : 0.062) * bend - 0.02 * sin(ph) * (1.0 - farU);
    float r = body.x * pow(max(sin(3.14159265 * pow(clamp(u, 0.0, 1.0), -0.6931 / log(body.y))), 0.0), body.z) + 0.009 * smoothstep(0.0, 0.1, u);
    float d = (length(vec2(p.y * (p.y < 0.0 ? 1.10 : 1.0), p.z)) - r) * 0.72;
    float over = max(abs(p.x) - 0.5, 0.0);
    if (over > 0.0) d = length(vec2(max(d, 0.0), over));
    if (kind == 2) d = pzBlend(d, pzLimb(p, vec3(0.44, -0.012, 0.0), vec3(0.535, -0.020, 0.0), 0.013), 0.03);
    if (kind == 0) d = pzBlend(d, pzLimb(p, vec3(0.25, -0.025, 0.0), vec3(0.47, -0.012, 0.0), 0.042), 0.05);                      // the heavy jaw
    // Chest fins, pointing out and a little down.
    float z = abs(p.z), outZ = z - body.x * 0.62;
    float droop = kind == 0 ? 0.35 + 0.18 * sin(ph * 1.0 + 1.0) : 0.55;
    vec3 a = vec3(p.x - (kind == 0 ? 0.20 : 0.21), p.y + 0.030 + droop * max(outZ, 0.0), outZ);
    d = pzBlend(d, pzFinShape(a, fins.x, fins.y, fins.z, 0.011), 0.025);
    // Fin on the back.
    vec3 b = vec3(p.x - (kind == 0 ? -0.18 : 0.05), p.z, p.y - body.x * (kind == 0 ? 0.62 : 0.82));
    d = pzBlend(d, pzFinShape(b, body.w, kind == 0 ? 0.07 : 0.115, kind == 1 ? 0.45 : 0.80, 0.009), 0.018);
    // Tail: upright in sharks, flat in whales and dolphins.
    vec3 t = kind == 3 ? vec3(p.x + 0.455, p.z, p.y) : vec3(p.x + 0.455, p.y, p.z);
    float up = kind == 3 && t.z < 0.0 ? 0.62 : 1.0;
    t.z = abs(t.z);
    return pzBlend(d, pzFinShape(t, fins.w * up, 0.10, 0.72, 0.010), 0.020);
}

// color de cada animal (animalColor del original)
vec3 pzSkin(vec3 p, vec3 n, int kind, float seed) {
  float under = smoothstep(0.25, -0.45, n.y + p.y*4.0);
  float spots = pzNoise(p.xz*34.0 + p.y*17.0 + seed);
  float fine = pzNoise(p.xz*90.0 + p.y*41.0 + seed);
  if (kind == 0) {
    vec3 c = mix(vec3(0.035,0.050,0.070), vec3(0.42,0.48,0.50), under*smoothstep(0.30, 0.62, spots + 0.22));
    if (abs(p.z) > 0.09) {
      c = mix(c, vec3(0.52,0.57,0.58), under*0.8);
    }
    float groove = 0.5 + 0.5*cos(atan2(p.z, -p.y)*34.0);
    c *= 1.0 - 0.55*groove*groove*groove*under*smoothstep(0.02, 0.12, p.x)*smoothstep(0.10, 0.07, abs(p.z));
    return c*(0.75 + 0.5*fine);
  }
  if (kind == 1) {
    float white = smoothstep(-0.030, -0.040, p.y - 0.030*smoothstep(-0.05, -0.25, p.x))*step(abs(p.z), 0.085)*smoothstep(-0.36, -0.30, p.x);
    white = max(white, smoothstep(1.0, 0.8, length((vec3(p.x, p.y, abs(p.z)) - vec3(0.31,0.030,0.062))/vec3(0.050,0.018,0.05))));
    return mix(vec3(0.010,0.013,0.018), vec3_splat(0.72), white);
  }
  if (kind == 2) {
    return mix(vec3(0.085,0.120,0.160), vec3(0.56,0.58,0.58), smoothstep(0.010, -0.030, p.y + 0.015*sin(p.x*14.0)))*(0.9 + 0.2*fine);
  }
  if (kind == 3) {
    return mix(vec3(0.095,0.120,0.135), vec3(0.62,0.63,0.60), smoothstep(-0.006, -0.018, p.y + 0.012*(spots - 0.5)))*(0.85 + 0.3*fine);
  }
  if (kind == 4) {
    return mix(vec3(0.020,0.026,0.036), vec3(0.60,0.62,0.62), under*smoothstep(0.62, 0.42, spots*0.4 + abs(p.z)*0.9));
  }
  float plate = smoothstep(0.35, 0.60, pzNoise(p.xz*15.0));
  bool shell = length((p - vec3(-0.03,0.0,0.0)).xz/vec2(0.285,0.22)) < 1.0;
  vec3 c = shell ? mix(vec3(0.30,0.27,0.14), vec3(0.150,0.085,0.030), plate) : mix(vec3(0.40,0.38,0.24), vec3(0.10,0.12,0.07), plate);
  return mix(c, vec3(0.62,0.56,0.36), under*0.8);
}

// donde esta cada animal. Se guardan solo los dos mas cercanos que toca este rayo.
// ra/rb: posicion desde la camara y largo. fa/fb: direccion y tipo
void pzPick(inout vec4 ra, inout vec4 fa, inout float da, inout vec4 rb, inout vec4 fb, inout float db,
            vec3 d, vec3 cam, float H, float t, vec2 start, float head, float speed, float y, float len, float kind, float seed) {
  vec2 f = vec2(cos(head), sin(head));
  vec2 side = vec2(-f.y, f.x);
  float w = 0.0017453*(20.0 + mod(seed*7.0, 25.0));
  float a = t*w + seed;
  vec2 at = start + f*(speed*0.3888889*t) + side*(150.0*sin(a));
  at = mod(at - cam.xz + 700.0, 1400.0) - 700.0;
  vec3 A = vec3(at.x, H + y + 55.0*sin(a*1.4 + seed), at.y);
  float size = len*1.18;
  float along = dot(A, d);
  if (along <= 0.0 || along >= db || dot(A, A) - along*along > size*size*0.33 || length(at) > 690.0) {
    return;
  }
  vec2 v = f*(speed*0.3888889) + side*(150.0*w*cos(a));
  vec4 r = vec4(A, size);
  vec4 fw = vec4(normalize(vec3(v.x, 55.0*1.4*w*cos(a*1.4 + seed), v.y)), kind);
  if (along < da) {
    rb = ra;
    fb = fa;
    db = da;
    ra = r;
    fa = fw;
    da = along;
  } else {
    rb = r;
    fb = fw;
    db = along;
  }
}

// marcha sobre la figura 3D y la ilumina como el original
vec4 pzMarch(vec4 r, vec4 fw, float along, vec3 d, vec3 sun, vec3 bright, vec3 deep, vec3 sunCol, float t, float H) {
  int kind = int(fw.w + 0.5);
  float len = r.w;
  float seed = fract(len*0.137)*37.0;
  vec3 f = fw.xyz;
  vec3 s0 = normalize(cross(f, vec3(0.0, 1.0, 0.0)));
  vec3 u0 = cross(s0, f);
  vec3 up = normalize(u0 + s0*(0.35*sin(t*0.21 + seed)));
  vec3 side = cross(f, up);
  vec3 ro = vec3(-dot(r.xyz, f), -dot(r.xyz, up), -dot(r.xyz, side))/len;
  vec3 rd = vec3(dot(d, f), dot(d, up), dot(d, side));
  // frecuencia de nado de cada especie
  float stroke = kind == 0 ? 0.9 : (kind == 1 ? 2.1 : (kind == 2 ? 4.2 : (kind == 3 ? 2.2 : (kind == 4 ? 1.0 : 1.35))));
  float ph = mod(t*stroke + seed, 6.2831853);
  float s = along/len - 0.6;
  float end = along/len + 0.6;
  float px = 0.0022*along/len;
  float near = 1000.0;
  float at = s;
  for (int k = 0; k < 24; k++) {
    float h = pzAnimalShape(ro + rd*s, kind, ph);
    if (h < near) {
      near = h;
      at = s;
    }
    if (h < px*0.5 || s > end) {
      break;
    }
    s += max(h, 0.003);
  }
  float cover = clamp(1.35 - near/px, 0.0, 1.0)*smoothstep(690.0, 560.0, length(r.xz));
  if (cover <= 0.01) {
    return vec4_splat(0.0);
  }
  vec3 p = ro + rd*at;
  float e = max(0.004, px);
  float d0 = pzAnimalShape(p, kind, ph);
  vec3 n = normalize(vec3(pzAnimalShape(p + vec3(e, 0.0, 0.0), kind, ph),
                          pzAnimalShape(p + vec3(0.0, e, 0.0), kind, ph),
                          pzAnimalShape(p + vec3(0.0, 0.0, e), kind, ph)) - d0);
  vec3 albedo = pzSkin(p, n, kind, seed);
  vec3 N = f*n.x + up*n.y + side*n.z;
  vec3 W = (f*p.x + up*p.y + side*p.z)*len;
  float web = pzWeb((W.xz + W.y*0.4)/75.0 + seed*0.13, t*0.6);
  // luz de la superficie, azul por todos lados y verde de la tierra por debajo
  float g = clamp(0.30 - 0.70*N.y, 0.0, 1.0);
  vec3 light = bright*(0.30 + 0.45*N.y + 0.15*N.y*N.y) + deep*1.2 + vec3(0.26,0.34,0.24)*g*sqrt(g)*(0.6 + 0.8*web);
  light += sunCol*max(dot(N, normalize(sun + vec3(0.0, 0.35, 0.0))), 0.0)*(0.70 + 2.2*web);
  float rim = clamp(1.0 + dot(N, d), 0.0, 1.0);
  vec3 c = albedo*light + bright*0.35*rim*rim*rim*(0.35 + 0.65*clamp(N.y + 0.4, 0.0, 1.0));
  // el agua de en medio
  float way = max(along - H/d.y, 0.0);
  vec3 fall = exp(-way*vec3(1.0/420.0, 1.0/1150.0, 1.0/1500.0)*0.55);
  c = c*fall + deep*1.4*(1.0 - exp(-way*vec3(1.0/420.0, 1.0/1150.0, 1.0/1500.0)*0.6));
  return vec4(sqrt(max(c, vec3_splat(0.0))), cover);
}

float pzOval(vec2 p, vec2 r) { return (length(p/r) - 1.0)*min(r.x, r.y); }

// medusa de cristal: campana que late, cuatro aros, brazos y tentaculos con luz que baja
vec3 pzJelly(vec3 col, vec3 d, vec3 cam, float H, float t, vec2 start, float head, float y, float len, vec3 top, vec3 low, float seed) {
  vec2 f = vec2(cos(head), sin(head));
  float a = t*0.0017453*(25.0 + mod(seed*7.0, 20.0)) + seed;
  vec2 at = start + f*(1.9444444*t) + vec2(-f.y, f.x)*(90.0*sin(a));
  at = mod(at - cam.xz + 700.0, 1400.0) - 700.0;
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
  float gone = smoothstep(690.0, 560.0, length(at));
  float halo = max(1.0 - length((q - vec2(0.0, 0.14))/vec2(0.52, 0.46)), 0.0);
  col += mix(top, vec3_splat(0.8), 0.35)*halo*halo*0.22*gone;
  vec3 glow = mix(top, vec3_splat(1.0), 0.18)*(dome*(0.42 + 0.40*ribs*smoothstep(0.2, 0.9, length(b/vec2(R, Hb)))) + rim*0.75)
            + mix(top, vec3(1.0,0.92,0.80), 0.55)*ring*0.95
            + mix(top, low, down)*(arms*(0.55 + 0.6*run) + strings*(0.55 + 0.9*run));
  float body = clamp(dome*0.58 + rim*0.4 + ring + arms*0.55 + strings*0.6, 0.0, 0.85)*gone;
  return col*(1.0 - body) + glow*gone;
}

// banco de peces girando en circulo
vec3 pzSchool(vec3 col, vec3 sea, vec3 d, vec3 cam, float H, float t, vec2 start, float y, float R) {
  vec2 at = mod(start + vec2(1.5555556, 0.0)*t - cam.xz + 700.0, 1400.0) - 700.0;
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
  float tail = step(-0.46, cell.x)*step(cell.x, -0.22)*step(abs(cell.y), (-0.20 - cell.x)*0.9);
  float fish = max(smoothstep(0.22, 0.14, length(cell*vec2(0.62, 1.0) - vec2(0.03, 0.0))), tail)*step(0.12, h)*smoothstep(690.0, 560.0, length(at));
  float flash = pow(0.5 + 0.5*sin(t*0.9 + h*40.0), 6.0);
  return mix(col, sea*0.55 + vec3(0.55,0.85,0.90)*(0.15 + flash), fish*0.85);
}

vec3 pzOcean(vec3 air, vec3 cam, vec3 d, vec3 sun, float rain, float t) {
  float cover = smoothstep(0.055, 0.26, d.y)*(1.0 - smoothstep(0.15, 0.85, pzNight(sun)));
  if (d.y <= 0.0 || pzNight(sun) > 0.85) {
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
  col = pzSchool(col, sea, d, cam, H, t, vec2(260.0, 300.0), 90.0, 130.0);
  col = pzSchool(col, sea, d, cam, H, t, vec2(950.0, 1000.0), 150.0, 110.0);
  col = pzSchool(col, sea, d, cam, H, t, vec2(1200.0, 200.0), 60.0, 95.0);
  vec4 ra = vec4_splat(0.0);
  vec4 fa = vec4_splat(0.0);
  vec4 rb = vec4_splat(0.0);
  vec4 fb = vec4_splat(0.0);
  float da = 100000.0;
  float db = 100000.0;
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(150.0, 100.0), 0.4, 44.0, 170.0, 270.0, 0.0, 1.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(210.0, 195.0), 0.4, 44.0, 140.0, 110.0, 0.0, 1.4);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(1050.0, 420.0), 2.6, 39.0, 240.0, 235.0, 0.0, 2.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(600.0, 1200.0), 4.4, 41.0, 190.0, 210.0, 0.0, 4.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(1250.0, 1050.0), 1.3, 39.0, 220.0, 330.0, 4.0, 5.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(350.0, 900.0), 5.5, 39.0, 160.0, 270.0, 4.0, 6.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(900.0, 200.0), 3.5, 36.0, 90.0, 120.0, 4.0, 7.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(200.0, 600.0), 2.3, 36.0, 130.0, 105.0, 4.0, 7.6);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(1100.0, 900.0), 0.9, 62.0, 120.0, 140.0, 1.0, 8.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(1010.0, 830.0), 0.9, 62.0, 145.0, 117.0, 1.0, 8.3);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(1080.0, 800.0), 0.9, 62.0, 100.0, 104.0, 1.0, 8.6);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(450.0, 1250.0), 2.0, 77.0, 90.0, 75.0, 2.0, 9.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(390.0, 1200.0), 2.0, 77.0, 105.0, 66.0, 2.0, 9.2);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(455.0, 1165.0), 2.0, 77.0, 75.0, 72.0, 2.0, 9.4);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(820.0, 480.0), 5.0, 77.0, 160.0, 70.0, 2.0, 9.7);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(760.0, 440.0), 5.0, 77.0, 185.0, 64.0, 2.0, 9.9);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(880.0, 430.0), 5.0, 77.0, 140.0, 78.0, 2.0, 10.1);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(1300.0, 1300.0), 3.9, 49.0, 130.0, 120.0, 3.0, 10.5);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(100.0, 1300.0), 5.9, 49.0, 60.0, 100.0, 3.0, 11.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(700.0, 80.0), 1.1, 49.0, 200.0, 110.0, 3.0, 11.6);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(700.0, 600.0), 1.8, 23.0, 70.0, 70.0, 5.0, 12.0);
  pzPick(ra, fa, da, rb, fb, db, d, cam, H, t, vec2(1150.0, 250.0), 4.9, 23.0, 110.0, 62.0, 5.0, 13.0);
  // primero el de atras, encima el de delante
  for (int c = 0; c < 2; c++) {
    float along = c == 0 ? db : da;
    if (along < 99999.0) {
      vec4 m = pzMarch(c == 0 ? rb : ra, c == 0 ? fb : fa, along, d, sun, bright, deep, sunCol, t, H);
      col = mix(col, m.rgb, m.a);
    }
  }
  col = pzJelly(col, d, cam, H, t, vec2(330.0, 250.0), 0.7, 200.0, 360.0, vec3(1.00,0.16,0.52), vec3(0.52,0.20,1.00), 0.3);
  col = pzJelly(col, d, cam, H, t, vec2(1000.0, 600.0), 2.9, 150.0, 260.0, vec3(0.10,0.72,1.00), vec3(0.62,0.25,1.00), 1.7);
  col = pzJelly(col, d, cam, H, t, vec2(850.0, 1100.0), 4.1, 120.0, 190.0, vec3(1.00,0.42,0.08), vec3(1.00,0.12,0.42), 3.1);
  col = pzJelly(col, d, cam, H, t, vec2(1300.0, 100.0), 5.3, 260.0, 340.0, vec3(0.50,0.18,1.00), vec3(0.10,0.70,1.00), 4.6);
  col = pzJelly(col, d, cam, H, t, vec2(200.0, 1000.0), 1.9, 180.0, 240.0, vec3(0.12,1.00,0.56), vec3(0.10,0.50,1.00), 5.9);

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

  col = mix(air, col, cover);
  // cumulos esponjosos en la franja de aire junto al horizonte
  if (d.y > 0.0 && d.y < 0.34) {
    vec2 cq = normalize(d.xz + 0.00001)*7.0 + vec2(t*0.004, 0.0);
    float ch = d.y*22.0;
    float puff = 0.50*pzNoise(cq + vec2(0.0, ch*0.5)) + 0.30*pzNoise(cq*2.6 + vec2(ch, 3.0)) + 0.20*pzNoise(cq*6.1 + vec2(5.0, ch*2.3));
    float shape = puff - 0.47 - abs(d.y - 0.085)*2.3;
    float a = smoothstep(0.0, 0.07, shape)*(1.0 - 0.8*rain);
    vec3 top = mix(vec3(1.02,1.02,1.04), vec3(1.12,0.70,0.52), gold);
    vec3 low = mix(vec3(0.56,0.70,0.94), vec3(0.50,0.36,0.62), gold);
    vec3 cloud = mix(low, top, smoothstep(0.0, 0.22, shape + (d.y - 0.085)*1.8))*(1.0 - 0.8*night);
    col = mix(col, cloud, a*(1.0 - smoothstep(0.15, 0.85, night)));
  }
  return col;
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
