$input v_color0, v_color1, v_fog, v_refl, v_texcoord0, v_lightmapUV, v_position, v_extra

#include <bgfx_shader.sh>
#include <pez/cielo.sh>

SAMPLER2D_AUTOREG(s_MatTexture);
SAMPLER2D_AUTOREG(s_SeasonsTexture);
SAMPLER2D_AUTOREG(s_LightMapTexture);

void main() {
  #if defined(DEPTH_ONLY_OPAQUE) || defined(DEPTH_ONLY) || defined(INSTANCING)
    gl_FragColor = vec4(1.0,1.0,1.0,1.0);
    return;
  #endif

  vec4 diffuse = texture2D(s_MatTexture, v_texcoord0);

  #ifdef ALPHA_TEST
    if (diffuse.a < 0.6) {
      discard;
    }
  #endif

  // minerales: las texturas marcan el brillo con alpha 252 o 253
  // en agua y cristal no hay minerales ni llamas: se ahorra una lectura
  #ifdef TRANSPARENT
    vec4 mark = vec4(0.0, 0.0, 0.0, 0.0);
  #else
    vec4 mark = texture2DLod(s_MatTexture, v_texcoord0, 0.0);
  #endif
  float glow = (mark.a > 0.988 && mark.a < 0.993) ? (mark.a > 0.989 ? 0.6 : 1.3) : 0.0;
  vec3 emit = glow*mark.rgb*mark.rgb;

  // normal de la cara, para saber si mira al sol
  vec3 n = normalize(cross(dFdx(v_position), dFdy(v_position)));
  if (dot(n, v_position) > 0.0) {
    n = -n;
  }
  vec3 sun = vec3(v_lightmapUV, 0.0);
  // de noche alumbra la luna, al lado contrario del sol
  float has = step(0.5, dot(sun, sun));
  vec3 lamp = sun.y < -0.05 ? -sun : sun;
  float facing = 0.15 + 0.85*max(dot(n, lamp), 0.0);
  float dusk = has*(1.0 - smoothstep(0.05, 0.45, abs(sun.y)));
  float day = has*smoothstep(-0.25, 0.30, sun.y);
  vec3 sunCol = mix(vec3(1.48,0.96,0.44), vec3(0.95,0.45,0.42), dusk);
  sunCol = mix(sunCol, vec3(0.10,0.17,0.38), has*(1.0 - smoothstep(-0.30, 0.0, sun.y)));

  float water = 0.0;
  #ifdef SEASONS
    diffuse.rgb *= mix(vec3(1.0,1.0,1.0), texture2D(s_SeasonsTexture, v_color1.xy).rgb*2.0, v_color1.z);
    diffuse.rgb *= v_color0.aaa*(v_extra.rgb + v_color0.r*facing*sunCol);
    diffuse.a = 1.0;
  #else
    water = v_extra.x;
    diffuse.rgb *= v_color0.rgb;
    if (water < 0.9) {
      diffuse.rgb *= vec3_splat(1.0) + v_extra.y*facing*sunCol;
    }
    #ifdef TRANSPARENT
      diffuse.a *= v_color0.a;
      if (water > 0.9) {
        diffuse.a = v_color0.a;
      }
    #else
      diffuse.a = 1.0;
    #endif
  #endif

  // caras de arriba reciben luz azulada del cielo; los lados, rebote calido
  if (water < 0.9) {
    diffuse.rgb *= mix(vec3(1.0,1.0,1.0), mix(vec3(1.04,0.97,0.92), vec3(0.96,1.01,1.09), max(n.y, 0.0)), day);
  }
  // sol bajo: la cara que lo mira se dora y la de atras queda en sombra
  #ifndef SEASONS
    if (water < 0.9) {
      float low = dusk*smoothstep(0.0, 0.35, v_extra.y)*(1.0 - v_extra.z);
      float toward = smoothstep(0.0, 0.7, dot(n, lamp));
      diffuse.rgb *= mix(vec3(1.0,1.0,1.0), mix(vec3(0.52,0.52,0.66), vec3(1.30,1.08,0.84), toward), low);
    }
  #endif
  diffuse.rgb += emit;
  #ifndef SEASONS
    // llamas y bloques luminosos: resaltan sus pixeles calidos y claros
    float hot = smoothstep(0.70, 0.95, mark.r)*smoothstep(0.15, 0.45, mark.r - mark.b);
    diffuse.rgb += (water > 0.9 ? 0.0 : 0.7*v_extra.z*hot)*mark.rgb;
  #endif
  diffuse.rgb += v_extra.a*mix(vec3(0.46,0.32,0.13), vec3(0.46,0.22,0.17), dusk);
  diffuse.rgb = mix(diffuse.rgb, v_refl.rgb, v_refl.a);
  // reflejo del sol y sus rayos en el agua (direccion en espejo)
  #ifdef TRANSPARENT
    if (water > 0.9) {
      vec3 r = normalize(v_position);
      r.y = abs(r.y);
      float open = clamp(v_extra.y*2.0, 0.0, 1.0);
      float s = max(dot(r, sun), 0.0);
      float s8 = s*s; s8 *= s8; s8 *= s8;
      float spot = s8*s8*s8;
      vec3 shine = open*(pezRays(r, sun, 0.0, 0.0)*1.1 + sunCol*spot*0.9);
      diffuse.rgb += shine;
      diffuse.a = min(diffuse.a + dot(shine, vec3(0.30,0.40,0.30)), 1.0);
    }
  #endif

  diffuse.rgb = mix(diffuse.rgb, v_fog.rgb, v_fog.a);

  // contraste suave sin quemar blancos
  if (water > 0.9) {
    diffuse.rgb = 1.2*diffuse.rgb/(1.0 + 0.25*diffuse.rgb);
  } else {
    // curva de tono: conserva el detalle en zonas muy iluminadas
    vec3 lin = 1.5*diffuse.rgb*diffuse.rgb;
    diffuse.rgb = sqrt(lin*(vec3_splat(1.0) + lin/6.25)/(vec3_splat(1.0) + lin));
  }
  // tono calido y color mas vivo de dia
  float gray = dot(diffuse.rgb, vec3(0.30,0.59,0.11));
  diffuse.rgb = mix(vec3_splat(gray), diffuse.rgb, 1.0 + (water > 0.9 ? 0.18 : 0.30)*day);
  vec3 c = clamp(diffuse.rgb, 0.0, 1.0);
  diffuse.rgb = mix(c, c*c*(vec3_splat(3.0) - 2.0*c), (water > 0.9 ? 0.0 : 0.22)*day);
  diffuse.rgb *= mix(vec3(1.0,1.0,1.0), water > 0.9 ? vec3(1.06,1.02,0.90) : vec3(1.15,1.01,0.76), day);

  // rayos que se cuelan entre las hojas al mirar hacia el sol
  if (water < 0.9 && v_refl.x > 0.01) {
    diffuse.rgb += 0.85*v_refl.x*pezRays(normalize(v_position), sun, v_refl.z, v_refl.y);
  }

  gl_FragColor = diffuse;
}
