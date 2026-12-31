$input v_color0, v_color1, v_fog, v_refl, v_texcoord0, v_lightmapUV, v_position, v_extra

#include <bgfx_shader.sh>
#include <pez/sueno.sh>

uniform vec4 TimeOfDay;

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
    if (water > 0.9 && under < 0.5 && n.y > 0.7) {
      // ondas suaves; frecuencias enteras para que no se noten cortes entre chunks
      vec2 p = v_refl.xz*0.3926991;
      float dist = length(v_position);
      vec2 g = vec2(0.83, 0.55)*cos(dot(p, vec2(5.0, 3.0)) + t*1.4);
      g += vec2(-0.27, 0.96)*cos(dot(p, vec2(-2.0, 7.0)) + t*1.9);
      g += vec2(0.83,-0.55)*cos(dot(p, vec2(9.0,-6.0)) + t*2.6)*0.7;
      g += vec2(-0.81,-0.59)*cos(dot(p, vec2(-11.0,-8.0)) + t*3.1)*0.5;
      g *= 0.045/(1.0 + 0.05*dist);
      vec3 wn = normalize(vec3(-g.x, 1.0, -g.y));
      vec3 dir = v_position/max(dist, 0.001);
      vec3 r = reflect(dir, wn);
      r.y = abs(r.y);
      float fres = 1.0 - clamp(-dot(dir, wn), 0.0, 1.0);
      float f = (0.12 + 0.78*fres*fres*fres)*v_refl.w;
      float rain = v_color1.x;
      vec3 sky = pzClouds(pzBase(r, sun, rain), r, sun, rain, t);
      diffuse.rgb = mix(diffuse.rgb, sky, f);
      diffuse.a = mix(diffuse.a, 1.0, f*0.7);
      // reflejo del sol o la luna y destellos blancos
      vec3 lightCol = mix(vec3(1.30,1.10,0.80), vec3(0.55,0.70,1.10), night);
      float s = max(dot(r, night > 0.5 ? -sun : sun), 0.0);
      float glint = pow(s, 120.0)*1.3;
      vec2 cell = v_refl.xz*5.0;
      float h = pzHash(floor(cell));
      if (h > 0.955) {
        float blink = max(sin(t*3.0 + h*400.0), 0.0);
        glint += smoothstep(0.45, 0.05, length(fract(cell) - 0.5))*blink*blink*(0.35 + s*s*s)/(1.0 + 0.03*dist);
      }
      glint *= v_refl.w*(1.0 - rain);
      diffuse.rgb += lightCol*glint;
      diffuse.a = min(diffuse.a + glint, 1.0);
    }
  #endif
  diffuse.rgb = mix(diffuse.rgb, v_fog.rgb, v_fog.a);

  // color vivo sin quemar blancos
  diffuse.rgb = 1.18*diffuse.rgb/(1.0 + 0.20*diffuse.rgb);
  float gray = dot(diffuse.rgb, vec3(0.30,0.59,0.11));
  diffuse.rgb = mix(vec3_splat(gray), diffuse.rgb, 1.22);

  gl_FragColor = diffuse;
}
