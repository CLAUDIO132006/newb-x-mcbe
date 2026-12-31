// Niebla Pro: color calido, capa baja y sol visible
// altura (bloque Y) donde termina la capa de niebla
#define NB_TOP 84.0

float nbDay(float tod) { return smoothstep(-0.25, 0.30, cos(6.2831853*tod)); }
vec3 nbSun(float tod) {
  float a = 6.2831853*tod;
  return vec3(-sin(a), cos(a), 0.0);
}
// color del aire segun la direccion: brilla hacia el sol
vec3 nbAir(vec3 dir, float tod) {
  vec3 sun = nbSun(tod);
  float day = nbDay(tod);
  float dusk = 1.0 - smoothstep(0.05, 0.50, abs(sun.y));
  vec3 col = mix(vec3(0.024,0.023,0.030), vec3(0.45,0.37,0.30), day);
  col = mix(col, vec3(0.38,0.24,0.18), dusk*0.7);
  float g = max(dot(dir, sun), 0.0);
  g *= g; g *= g*g;
  col += smoothstep(-0.20, 0.10, sun.y)*g*mix(vec3(0.34,0.25,0.13), vec3(0.45,0.22,0.08), dusk);
  return col;
}
// rel: punto respecto a la camara; eyeY y p: alturas y posicion en el mundo
float nbFog(vec3 rel, vec3 p, float eyeY, float t, float density) {
  float dist = length(rel);
  float top = NB_TOP + 3.0*sin(p.x*0.045 + t*0.12)*sin(p.z*0.037 - t*0.09);
  // que parte del camino hasta el punto va dentro de la capa
  float lo = min(eyeY, p.y);
  float hi = max(eyeY, p.y);
  float inside = clamp((top - lo)/max(hi - lo, 0.5), 0.0, 1.0);
  float swirl = sin(p.x*0.19 + t*0.30)*sin(p.z*0.15 - t*0.23);
  float d = dist*inside*(1.0 + 0.40*swirl);
  // dentro: muy espesa. fuera: solo una bruma ligera
  return 1.0 - exp(-d*density - dist*0.007);
}
