$input a_indices, a_color0, a_normal, a_position, a_texcoord0
#ifdef INSTANCING
  $input i_data1, i_data2, i_data3
#endif
$output v_color0, v_fog, v_light, v_texcoord0, v_edgemap, v_glow

#include <bgfx_shader.sh>
#include <MinecraftRenderer.Materials/DynamicUtil.dragonh>
#include <MinecraftRenderer.Materials/TAAUtil.dragonh>
#include <newb/main.sh>
#include <pez/sueno.sh>

uniform vec4 FogControl;
uniform vec4 FogColor;
uniform vec4 TileLightColor;
uniform vec4 OverlayColor;
uniform mat4 Bones[8];
uniform vec4 UVAnimation;
uniform vec4 TimeOfDay;
uniform vec4 ViewPositionAndTime;
uniform vec4 CameraPosition;
uniform vec4 RenderDistance;


void main() {
  mat4 World = u_model[0];

  World = mul(World, Bones[int(a_indices)]);

  vec2 texcoord0 = a_texcoord0;
  texcoord0 = applyUvAnimation(texcoord0, UVAnimation);

  vec3 worldPosition;
  #if defined(INSTANCING)
    mat4 model = mtxFromCols(i_data1, i_data2, i_data3, vec4(0.0, 0.0, 0.0, 1.0));
    worldPosition = instMul(model, vec4(a_position, 1.0)).xyz;
  #else
    worldPosition = mul(World, vec4(a_position, 1.0)).xyz;
  #endif

  vec4 position = jitterVertexPosition(worldPosition);

  #if !(defined(DEPTH_ONLY_OPAQUE) || defined(DEPTH_ONLY) || defined(INSTANCING))
    nl_environment env = nlDetectEnvironment(TimeOfDay.x, FogColor.rgb, FogControl.xyz);
    nl_skycolor skycol = nlSkyColors(env);

    float relativeDist = position.z/FogControl.z;

    vec3 viewDir = normalize(worldPosition.xyz);
    viewDir.y = -viewDir.y;

    vec4 fogColor;
    fogColor.rgb = nlRenderSky(skycol, env, viewDir, ViewPositionAndTime.w, false);
    fogColor.a = nlRenderFogFade(relativeDist, FogColor.rgb, FogControl.xy);

    if (env.nether) {
      // blend fog with void color
      fogColor.rgb = colorCorrectionInv(FogColor.rgb);
    }

    vec3 light = nlEntityLighting(skycol, env, a_position, a_normal, worldPosition.xyz, World, TileLightColor, OverlayColor, skycol.horizonEdge, ViewPositionAndTime.w, TimeOfDay.x, RenderDistance.x, CameraPosition.xyz);

    v_texcoord0 = texcoord0;
    v_color0 = a_color0;
    v_fog = vec4(pzBase(normalize(vec3(worldPosition.x, 0.02*length(worldPosition), worldPosition.z)), pzSunDir(TimeOfDay.x), 0.0), fogColor.a);
    // niebla bajo el agua
    if (env.underwater) {
      float night = pzNight(pzSunDir(TimeOfDay.x));
      v_fog = vec4(pzSeaColor(night, 0.7), max(v_fog.a, 1.0 - exp(-0.07*length(worldPosition))));
    }
    // datos del brillo: color que cambia segun el lugar, pulso y oscuridad
    vec3 gp = worldPosition.xyz + mod(CameraPosition.xyz, vec3_splat(256.0));
    float dark = 1.0 - smoothstep(0.25, 0.75, max(TileLightColor.r, max(TileLightColor.g, TileLightColor.b)));
    dark = max(dark, pzNight(pzSunDir(TimeOfDay.x)));
    if (env.underwater) {
      dark = max(dark, 0.6);
    }
    v_glow = vec4(pzNoise(gp.xz*0.32 + vec2_splat(gp.y*0.17))*1.8 + 0.35,
                  gp.y*0.35 + pzNoise(gp.xz*0.7 + vec2_splat(gp.y*0.45))*1.2,
                  0.8 + 0.2*sin(mod(ViewPositionAndTime.w, 3600.0)*1.1 + dot(floor(gp), vec3(1.7, 0.9, 2.3))),
                  dark);
    v_light = vec4(light, 1.0);
    #ifdef NL_ENTITY_EDGE_HIGHLIGHT
      v_edgemap = nlEntityEdgeHighlightPreprocess(texcoord0);
    #else
      v_edgemap = vec4_splat(0.0);
    #endif
  #endif
  gl_Position = position;
}