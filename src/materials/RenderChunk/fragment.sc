$input v_color0, v_color1, v_fog, v_texcoord0, v_extra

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
  vec3 tex = diffuse.rgb;

  #ifdef SEASONS
    diffuse.rgb *= mix(vec3(1.0,1.0,1.0), texture2D(s_SeasonsTexture, v_color1.xy).rgb*2.0, v_color1.z);
    diffuse.rgb *= v_color0.aaa*v_extra.rgb;
    diffuse.a = 1.0;
  #else
    diffuse.rgb *= v_color0.rgb;
    #ifdef TRANSPARENT
      diffuse.a *= v_color0.a;
    #else
      diffuse.a = 1.0;
    #endif
    // fuego y lava resaltan en la oscuridad
    float hot = smoothstep(0.70, 0.95, tex.r)*smoothstep(0.15, 0.45, tex.r - tex.b);
    diffuse.rgb += 0.7*v_extra.a*hot*tex;
  #endif

  // colores apagados
  float gray = dot(diffuse.rgb, vec3(0.30,0.59,0.11));
  diffuse.rgb = mix(diffuse.rgb, vec3_splat(gray), 0.42*(1.0 - v_extra.a));
  diffuse.rgb = mix(diffuse.rgb, v_fog.rgb, v_fog.a);

  gl_FragColor = diffuse;
}
