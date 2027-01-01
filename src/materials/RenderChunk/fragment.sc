$input v_color0, v_color1, v_fog, v_refl, v_texcoord0, v_lightmapUV, v_position, v_extra

#include <bgfx_shader.sh>
#include <pez/opcion.sh>
#include <pez/sueno.sh>

uniform vec4 TimeOfDay;
uniform vec4 CameraPosition;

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
  vec3 tex = diffuse.rgb;
  float night = v_lightmapUV.x;
  float under = step(0.5, v_lightmapUV.y)*step(v_lightmapUV.y, 1.5);
  float nether = step(1.5, v_lightmapUV.y);
  vec3 sun = pzSunDir(TimeOfDay.x);

  // cara que mira al sol (o a la luna)
  vec3 n = normalize(cross(dFdx(v_position), dFdy(v_position)));
  if (dot(n, v_position) > 0.0) {
    n = -n;
  }
  float facing = max(dot(n, night > 0.5 ? -sun : sun), 0.0);
  vec3 sunCol = mix(mix(vec3(0.62,0.55,0.40), vec3(0.95,0.52,0.24), pzGold(sun)), vec3(0.10,0.16,0.36), night);

  float water = 0.0;
  float t = 0.0;
  #ifdef SEASONS
    diffuse.rgb *= mix(vec3(1.0,1.0,1.0), texture2D(s_SeasonsTexture, v_color1.xy).rgb*2.0, v_color1.z);
    diffuse.rgb *= v_color0.aaa*(v_extra.rgb + v_extra.a*facing*sunCol);
    diffuse.a = 1.0;
  #else
    water = v_extra.x;
    t = v_extra.w;
    diffuse.rgb *= v_color0.rgb*(vec3_splat(1.0) + v_extra.y*(0.25 + 0.75*facing)*sunCol*(1.0 - water));
    #ifdef TRANSPARENT
      diffuse.a *= v_color0.a;
    #else
      diffuse.a = 1.0;
    #endif
  #endif

  vec3 wp = v_refl.xyz;
  vec3 emit = vec3(0.0, 0.0, 0.0);
  vec3 living = vec3(0.0, 0.0, 0.0);
  #ifndef TRANSPARENT
    // minerales marcados por su textura
    vec4 mark = texture2DLod(s_MatTexture, v_texcoord0, 0.0);
    if (mark.a > 0.988 && mark.a < 0.993) {
      emit += (mark.a > 0.989 ? 0.6 : 1.3)*mark.rgb*mark.rgb;
    }
    float hi = max(tex.r, max(tex.g, tex.b));
    float lo = min(tex.r, min(tex.g, tex.b));
    float sat = (hi - lo)/max(hi, 0.01);
    #if defined(ALPHA_TEST) && !defined(SEASONS)
      // flores, hongos y corales: recortes sin tinte y de color vivo
      bool plain = abs(v_color1.r - v_color1.g) + abs(v_color1.g - v_color1.b) < 0.001;
      bool wood = tex.r > tex.g && tex.g > tex.b && tex.g > 0.5*tex.r && tex.g < 0.85*tex.r;
      if (plain && !wood && sat > 0.55 && hi > 0.55) {
        // misma formula de brillo que las flores del shader Java
        float hue = pzNoise(wp.xz*0.23 + vec2(wp.y*0.10 + 11.0, 0.0))*2.2;
        vec3 rb = 0.5 + 0.5*cos(6.2831853*(vec3(0.0, 0.67, 0.33) + hue));
        vec3 lin = pow(tex, vec3_splat(2.2));
        float top = max(lin.r, max(lin.g, lin.b));
        vec3 tint = mix(rb*rb, lin/max(top, 0.02), smoothstep(0.25, 0.65, sat)*0.85);
        float part = 1.0 - smoothstep(-0.01, 0.07, lin.g - max(lin.r, lin.b));
        float pulse = 0.80 + 0.20*sin(t*1.1 + dot(floor(wp), vec3(1.7, 0.9, 2.3)));
        living = tint*(0.12 + 1.1*top*top)*part*pulse*1.15*night;
      }
    #endif
    // destellos de colores en nieve de noche
    if (night > 0.3 && lo > 0.82 && v_extra.a >= 0.0) {
      vec3 cell = floor(wp*7.0);
      float h = pzHash(cell.xz + cell.y*13.7);
      if (h > 0.975) {
        vec3 hue = 0.5 + 0.5*cos(6.2831853*(vec3(0.0, 0.33, 0.67) + fract(h*91.0)));
        emit += hue*night*(0.5 + 0.5*sin(t*3.0 + h*200.0))*0.9;
      }
    }
    // redes de luz sobre el fondo y plantas acuaticas que brillan
    if (under > 0.5) {
      if (n.y > 0.7) {
        float w = pzNoise(wp.xz*1.3 + vec2(t*0.35, t*0.15)) + pzNoise(wp.xz*2.2 - vec2(t*0.20, t*0.30));
        float c = max(1.0 - abs(w - 1.0)*5.0, 0.0);
        diffuse.rgb += diffuse.rgb*vec3(0.55,1.00,0.95)*c*c*(0.9 - 0.5*night);
      }
      #ifdef ALPHA_TEST
        emit += tex*vec3(0.55,1.00,0.95)*(0.30 + 0.60*night);
      #endif
    }
    // fondo marino: puntos de luz
    if (under > 0.5 && n.y > 0.7) {
      vec2 cell = floor(wp.xz*4.0);
      float h = pzHash(cell);
      if (h > 0.93) {
        vec2 f = fract(wp.xz*4.0) - 0.5;
        emit += mix(vec3(0.10,0.90,0.85), vec3(0.75,0.35,1.00), step(0.965, h))*smoothstep(0.45, 0.05, length(f))*(0.35 + 0.65*night);
      }
    }
    // grietas brillantes del nether en roca oscura rojiza
    if (nether > 0.5 && tex.r > 1.25*tex.g && hi < 0.62) {
      vec2 p = wp.xz*0.9 + wp.y*vec2(0.7, 0.5);
      float c = max(1.0 - abs(pzNoise(p) - 0.5)*14.0, 0.0);
      emit += vec3(1.25,0.36,0.04)*c*c*(0.8 + 0.2*sin(t*1.3 + p.x));
    }
  #endif
  #ifndef SEASONS
    float hot = smoothstep(0.70, 0.95, tex.r)*smoothstep(0.15, 0.45, tex.r - tex.b);
    emit += 0.7*v_extra.z*hot*(1.0 - water)*tex;
  #endif
  diffuse.rgb = sqrt(diffuse.rgb*diffuse.rgb + living) + emit;

  #if defined(TRANSPARENT) && !defined(SEASONS)
    if (water > 0.9) {
      // agua lisa de color: no se usa la textura original
      diffuse = vec4(v_color0.rgb*0.72, v_color0.a*0.72);
      float dist = length(v_position);
      vec3 dir = v_position/max(dist, 0.001);
      float open = v_refl.w;
      float rain = v_color1.x;
      vec3 lightDir = night > 0.5 ? -sun : sun;
      vec2 g = pzWaveSlope(v_refl.xz, t)/(1.0 + 0.04*dist);
      if (n.y > 0.7 && under < 0.5) {
        // vista desde arriba: reflejo, sol, luna y destellos
        vec3 wn = normalize(vec3(-g.x, 1.0, -g.y));
        vec3 r = reflect(dir, wn);
        r.y = abs(r.y);
        float fres = 1.0 - clamp(-dot(dir, wn), 0.0, 1.0);
        float f = (0.12 + 0.78*fres*fres*fres)*open;
        vec3 sky = pzBase(r, sun, rain);
        if (f > 0.2 && dist < 80.0) {
          sky = pzClouds(sky, r, sun, rain, t);
        }
        diffuse.rgb = mix(diffuse.rgb, sky, f);
        diffuse.a = mix(diffuse.a, 1.0, f*0.7);
        float s = max(dot(r, lightDir), 0.0);
        vec3 lightCol = mix(vec3(1.30,1.10,0.80), vec3(0.55,0.70,1.10), night);
        vec3 add = lightCol*pow(s, 120.0)*1.3;
        vec3 sp = vec3(0.0, 0.0, 0.0);
        if (dist < 90.0) {
          sp = pzGlitter(v_refl.xz, dist, t);
        }
        add += sp*(0.35 + 1.6*s*s*s)*smoothstep(90.0, 30.0, dist);
        add += sp*vec3(0.02, 0.22, 1.0)*0.5*night;
        float noon = smoothstep(0.75, 0.95, sun.y);
        if (noon > 0.0) {
          add += vec3(1.0, 0.99, 0.95)*pzSunSparks(v_refl.xz, v_position, t)*noon*1.4;
        }
        add *= open*(1.0 - rain);
        diffuse.rgb += add;
        diffuse.a = min(diffuse.a + max(add.r, max(add.g, add.b)), 1.0);
      } else if (n.y < -0.7 && under > 0.5) {
        // vista desde abajo: ventana redonda al cielo y, fuera de ella, espejo del fondo del mar
        vec3 wn = normalize(vec3(g.x, -1.0, g.y));
        vec3 bent = refract(dir, wn, 1.333);
        float day = 1.0 - night;
        if (dot(bent, bent) > 0.0 && bent.y > 0.0) {
          vec3 sky = pzClouds(pzBase(bent, sun, rain), bent, sun, rain, t);
          float disc = pow(max(dot(bent, lightDir), 0.0), 300.0);
          sky += mix(vec3(1.3,1.1,0.8), vec3(0.4,0.6,1.0), night)*disc*(1.0 - rain);
          diffuse = vec4(mix(diffuse.rgb*0.4, sky*vec3(0.75,0.98,1.0), open), mix(0.90, 0.60, open));
        } else {
          vec3 r = reflect(dir, wn);
          float up = smoothstep(-0.75, 0.95, r.y);
          vec3 deep = mix(vec3(0.00,0.03,0.06), vec3(0.04,0.18,0.55), day);
          vec3 shallow = mix(vec3(0.02,0.16,0.20), vec3(0.08,0.80,0.82), day);
          vec3 mirror = mix(deep*0.75, mix(deep, shallow, 0.62), up*up)*(0.25 + 0.75*open);
          diffuse = vec4(mirror, 0.92);
        }
        // chispas turquesa bajo la superficie
        vec3 sp = pzGlitter(v_refl.xz*0.6, dist, t*0.45)*vec3(0.12, 1.0, 0.66)*(0.5 + 0.9*max(night, 1.0 - open));
        diffuse.rgb += sp*smoothstep(90.0, 30.0, dist);
      } else if (abs(n.y) < 0.5) {
        // cascadas: espuma que cae
        vec2 p = vec2(v_refl.x + v_refl.z, v_refl.y);
        float a = pzNoise(vec2(p.x*3.1, p.y*0.35 + t*2.6));
        float b = pzNoise(vec2(p.x*7.7 + 9.0, p.y*0.6 + t*4.1));
        float foam = 0.22 + smoothstep(0.30, 0.80, a*0.6 + b*0.5)*0.75;
        diffuse.rgb = mix(diffuse.rgb, mix(vec3(0.92,0.98,1.0), vec3(0.12,0.20,0.38), night), foam*0.7);
        diffuse.a = min(diffuse.a + foam*0.25, 1.0);
      }
    }
  #endif
  diffuse.rgb = mix(diffuse.rgb, v_fog.rgb, v_fog.a);
  if (under > 0.5) {
    // agua densa: el rojo se apaga primero y todo se tine del color del mar con la distancia
    float reach = length(v_position);
    vec3 T = exp(-vec3(0.20, 0.075, 0.055)*reach);
    diffuse.rgb = diffuse.rgb*T + pzSeaColor(night, 0.7)*(vec3_splat(1.0) - T);
    diffuse.a = max(diffuse.a, 1.0 - T.g);
  }
  #ifndef TRANSPARENT
    if (nether < 0.5 && (night > 0.5 || under > 0.5)) {
      float open = 1.0;
      #ifndef SEASONS
        open = max(v_extra.y, under);
      #endif
      if (open > 0.0) {
        vec3 ro = mod(CameraPosition.xyz, vec3_splat(256.0));
        float reach = length(v_position);
        diffuse.rgb += pzMotes(ro, v_position/max(reach, 0.001), min(reach, 60.0), t, under > 0.5)*open;
      }
    }
  #endif

  #if defined(PZ_PRUEBA) && defined(TRANSPARENT) && !defined(SEASONS)
    // prueba de orilla: cada color es un nivel distinto del dato que manda el juego
    if (water > 0.9) {
      float k = floor(v_color1.y*10.0);
      vec3 band = 0.5 + 0.5*cos(6.2831853*(vec3(0.0, 0.67, 0.33) + k*0.17));
      diffuse = vec4(band, 1.0);
    }
  #endif

  // color vivo sin quemar blancos
  diffuse.rgb = 1.18*diffuse.rgb/(1.0 + 0.20*diffuse.rgb);
  float gray = dot(diffuse.rgb, vec3(0.30,0.59,0.11));
  diffuse.rgb = mix(vec3_splat(gray), diffuse.rgb, 1.22);

  gl_FragColor = diffuse;
}
