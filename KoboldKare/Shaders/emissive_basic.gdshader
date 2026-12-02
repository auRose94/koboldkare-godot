// Port of Unity "EmissiveBasic" (Assets/KoboldKare/Shaders/EmissiveBasic.shader) —
// opaque lit surface: albedo = _BaseColor x vertex color, and the SAME color is
// also emitted (the material glows), smoothness 0.5 / metallic 0.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// DepthNormals/Meta/SceneSelection passes are pipeline plumbing Godot handles
// internally or ignores.
//
// This is the LIT TEMPLATE for the remaining game shaders — every one left is a
// Blend One Zero opaque PBR surface (four of them alpha-blended instead). Unity's
// surf outputs map onto Godot lit builtins:
//   Albedo          -> ALBEDO
//   Emission        -> EMISSION (URP adds it when _EMISSION is defined)
//   Metallic        -> METALLIC
//   Smoothness s    -> ROUGHNESS = 1 - s (Unity smoothness is Godot roughness's inverse)
//   Specular color  -> unused here: no _SPECULAR_SETUP define, so URP runs the metallic
//     workflow and surfaceData.specular is dead input; Godot's SPECULAR float stays
//     at its 0.5 default.
//   Occlusion       -> OCCLUSION (1 = no-op, left unwritten)
//   Normal          -> NORMAL_MAP / NORMAL (none here: graph writes (0,0,1))
//
// Engine-managed approximations (URP plumbing Godot does its own way):
// - inputData.bakedGI / SH sampling / vertexLighting: Godot computes ambient and
//   per-vertex lighting from the environment itself.
// - ASE_FOG is defined in this shader; Unity mixes fog via MixFog(). Godot applies
//   its own environment fog to lit materials automatically — no manual mix needed.
// - Shadow multi_compiles (_MAIN_LIGHT_SHADOWS etc.): Godot's light pipeline.
//
// Translation notes:
// - Blend One Zero, One Zero -> opaque replace: default Godot blending (no blend mode).
// - ZWrite On / Cull Back / Queue Geometry -> defaults; no render modes beyond lit.
// - Vertex color: Unity IN.ase_color = mesh COLOR attribute; Godot's fragment COLOR
//   is the interpolated vertex color (meshes without colors get white).
// - Dead Unity branches dropped: _TRANSMISSION_ASE/_TRANSLUCENCY_ASE/_REFRACTION_ASE/
//   ASE_FINAL_COLOR_ALPHA_MULTIPLY/_ALPHATEST_ON/_CLEARCOAT/_DBUFFER/TESSELLATION_ON
//   are not defined by this shader's Properties/defines.
shader_type spatial;

uniform vec4 _BaseColor = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	// Unity frag(), lines 484-493 + SurfaceData assembly (578-585) + UniversalFragmentPBR.
	vec4 temp_output_14_0 = _BaseColor * COLOR;
	ALBEDO = temp_output_14_0.rgb;   // float3 Albedo
	EMISSION = temp_output_14_0.rgb;   // float3 Emission (same color)
	METALLIC = 0.0;   // float Metallic = 0
	ROUGHNESS = 0.5;   // Smoothness = 0.5 -> roughness = 1 - smoothness
}
