$input v_color0, v_color1, v_fog, v_refl, v_texcoord0, v_lightmapUV, v_extra

#include <bgfx_shader.sh>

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
  vec4 mark = texture2DLod(s_MatTexture, v_texcoord0, 0.0);
  float glow = (mark.a > 0.988 && mark.a < 0.993) ? (mark.a > 0.989 ? 0.6 : 1.3) : 0.0;
  vec3 emit = glow*mark.rgb*mark.rgb;

  float water = 0.0;
  #ifdef SEASONS
    diffuse.rgb *= mix(vec3(1.0,1.0,1.0), texture2D(s_SeasonsTexture, v_color1.xy).rgb*2.0, v_color1.z);
    diffuse.rgb *= v_color0.aaa*v_extra.rgb;
    diffuse.a = 1.0;
  #else
    water = v_extra.x;
    diffuse.rgb *= v_color0.rgb;
    #ifdef TRANSPARENT
      diffuse.a *= v_color0.a;
      if (water > 0.9) {
        diffuse.a = v_color0.a;
      }
    #else
      diffuse.a = 1.0;
    #endif
  #endif

  diffuse.rgb += emit;
  diffuse.rgb += v_extra.a*vec3(0.30,0.16,0.14);
  diffuse.rgb = mix(diffuse.rgb, v_refl.rgb, v_refl.a);
  diffuse.rgb = mix(diffuse.rgb, v_fog.rgb, v_fog.a);

  // contraste suave sin quemar blancos
  diffuse.rgb = 1.15*diffuse.rgb/(1.0 + 0.15*diffuse.rgb);

  gl_FragColor = diffuse;
}
