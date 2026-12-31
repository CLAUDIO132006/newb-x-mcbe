// Niebla: color y densidad compartidos por terreno, cielo y mobs
float nbDay(float tod) { return smoothstep(-0.25, 0.30, cos(6.2831853*tod)); }
vec3 nbColor(float tod) {
  return mix(vec3(0.022,0.026,0.034), vec3(0.40,0.42,0.43), nbDay(tod));
}
// rel: posicion respecto a la camara; p: posicion en el mundo
float nbFog(vec3 rel, vec3 p, float t, float density) {
  float d = max(length(rel) - 3.0, 0.0);
  float swirl = sin(p.x*0.17 + t*0.25)*sin(p.z*0.13 - t*0.19);
  d *= 1.0 + 0.32*swirl + clamp(-rel.y*0.03, -0.25, 0.35);
  return 1.0 - exp(-d*density);
}
