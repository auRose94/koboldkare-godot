// Port of Unity "FluidStream" (Assets/KoboldKare/Shaders/FluidStream.shader) —
// the fluid stream emitted along a PenetrationTech spline: the mesh vertices are
// bent by the penetration_deform include's ToCatmullRomSpace_float (positions
// only; normals/tangents stay geometric), the stream body is carved by
// |local.y|/_Length between _StartClip/_EndClip, and the surface is a metallic-
// smooth PBR tinted _FluidColor, whitening toward the rim by the UNSATURATED
// fresnel, a flow texture (local x8, y scrolled by raw time), and a matcap —
// exactly the cum_stream/nipple_pump camera-basis matcap.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly passes run the same vertex
// bend in Unity — Godot's shadow pass runs this vertex() too, matching.
//
// LIVE branches: _ALPHATEST_ON (clip(Alpha - 0.5) -> ALPHA_SCISSOR_THRESHOLD;
// the segment carve works because Alpha itself is 0/1), ASE_FOG (Godot env
// fog), ASE_ABSOLUTE_VERTEX_POS IS DEFINED -> the vertex is REPLACED by the
// bent position (no color gate here — unlike Dick's COLOR.r gate).
// DEAD branches dropped: no _NORMALMAP (Normal = (0,0,1) tangent == geometric
// normal — nothing written), no _EMISSION, no _SPECULAR_SETUP (metallic
// workflow, Specular dead), _DBUFFER, LOD_FADE_CROSSFADE, tessellation.
//
// Translation notes:
// - ToCatmullRomSpace_float comes from penetration_deform.gdshaderinc; with the
//   feeder uniforms zeroed it is inert (documented there). Unity discards the
//   bent NORMAL/TANGENT outputs (originals used) — kept faithful.
// - o.ase_texcoord8 = v.vertex packs the PRE-displacement local position, used
//   by the fragment for BOTH the flow uv (x8, y+2t) and the segment carve —
//   carried as a varying.
// - Matcap: tanToWorld rows dotted with (0,0,1) == the world geometric normal,
//   fed through the camera-basis (view-dir x camera-up) matcap uv (g7/g8 chain,
//   identical to cum_stream.gdshader).
// - The whitening mix t = saturate(max(fresnel, flowTex.r, matcap.r)) — the
//   fresnel itself (_Bias + _Scale * pow(max(1-NdotV, 0.0001), _Power)) is
//   UNSATURATED, only bounded by the outer saturate (family convention).
// - Segment carve: Alpha = saturate(min(sign(t - _StartClip), -sign(t -
//   _EndClip))) — 1 strictly between the two clip distances (sign() zeros make
//   the exact boundaries INVISIBLE, matching sign()).
// - Smoothness = 0.95 -> ROUGHNESS 0.05; Metallic = 0; Emission = 0 (unwritten).
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Vertex stage otherwise passthrough; engine-managed bakedGI/SH/vertexLight/
//   fog/shadow plumbing (see emissive_basic header).
shader_type spatial;

global uniform vec4 _TimeParameters;   // fed by the URPGlobals autoload

#include "penetration_deform.gdshaderinc"

uniform vec4 _FluidColor = vec4(0.3725525, 0.5084341, 0.8679245, 1.0);
uniform float _Bias = 0.3;   // Range(0, 1)
uniform float _Scale = 1.0;  // Range(0, 100)
uniform float _Power = 5.0;  // Range(1, 20)
uniform float _Length = 0.0; // Float
uniform float _StartClip = 0.0;
uniform float _EndClip = 0.0;
uniform sampler2D _TextureSample0 : source_color;
uniform sampler2D _Matcap : source_color;
// Runtime-fed penetrator frame (CatmullDeformer.cs) — include feeder uniforms.
uniform vec3 _DickRootWorld = vec3(0.0, 0.0, 0.0);
uniform vec3 _DickForwardWorld = vec3(0.0, 0.0, 0.0);
uniform vec3 _DickRightWorld = vec3(0.0, 0.0, 0.0);
uniform vec3 _DickUpWorld = vec3(0.0, 0.0, 0.0);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_vertex;   // Unity ase_texcoord8 = v.vertex (PRE-displacement)

// URP SafeNormalize — zero-length input returns zero.
vec3 safeNormalize(vec3 v) {
	float l = length(v);
	if (l > 0.000001) {
		return v / l;
	}
	return v;
}

void vertex() {
	// Unity VertexFunction(): Catmull-Rom bend (positions only), ABSOLUTE replace.
	vec3 ase_worldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 worldNormal50 = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Godot vertex TANGENT is vec3 — handedness recovered from the engine binormal.
	float tangentW = sign(dot(cross(NORMAL, TANGENT), BINORMAL));
	vec3 worldTangentXYZ = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz);
	vec4 worldTangent50 = vec4(worldTangentXYZ, tangentW);
	vec3 worldPositionOUT = vec3(0.0);
	vec3 worldNormalOUT = vec3(0.0);
	vec4 worldTangentOUT = vec4(0.0);
	ToCatmullRomSpace_float(_DickRootWorld, ase_worldPos, _DickForwardWorld, _DickUpWorld,
		_DickRightWorld, worldNormal50, worldTangent50, worldPositionOUT, worldNormalOUT, worldTangentOUT);
	vec3 bentObjectPos = (inverse(MODEL_MATRIX) * vec4(worldPositionOUT, 1.0)).xyz;
	local_vertex = VERTEX;   // o.ase_texcoord8 = v.vertex — PRE-displacement
	VERTEX = bentObjectPos;  // ASE_ABSOLUTE_VERTEX_POS: replace
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;   // Unity keeps the ORIGINAL normal (bent OUT discarded)
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Unity frag(), lines 553-624 + clip (630-632) + SurfaceData + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);

	// Segment carve along the local Y (pre-displacement local pos).
	float temp_output_91_0 = clamp(abs(local_vertex.y) / _Length, 0.0, 1.0);
	float Alpha = clamp(min(sign(temp_output_91_0 - _StartClip), -sign(temp_output_91_0 - _EndClip)), 0.0, 1.0);

	// Flow texture + fresnel + matcap whitening (cum_stream matcap chain).
	vec3 break28 = local_vertex * 8.0;
	float mulTime20 = _TimeParameters.x * 2.0;
	vec2 appendResult25 = vec2(break28.x, break28.y + mulTime20);
	float fresnelNdotV9 = dot(worldNormal, worldViewDirection);
	float fresnelNode9 = (_Bias + _Scale * pow(max(1.0 - fresnelNdotV9, 0.0001), _Power));
	vec3 normalizeResult27_g8 = normalize(worldViewDirection);   // Unity: normalize(camera - worldPos)
	vec3 viewToWorldDir6_g7 = normalize((INV_VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 normalizeResult31_g8 = normalize(viewToWorldDir6_g7);
	vec3 normalizeResult29_g8 = normalize(cross(normalizeResult27_g8, normalizeResult31_g8));
	float dotResult10_g7 = dot(normalizeResult29_g8, worldNormal);
	float dotResult11_g7 = dot(cross(normalizeResult29_g8, normalizeResult27_g8), worldNormal);
	vec2 appendResult12_g7 = vec2(dotResult10_g7, dotResult11_g7);
	vec4 lerpResult10 = mix(_FluidColor, vec4(1.0, 1.0, 1.0, 0.0), clamp(
		max(max(fresnelNode9, texture(_TextureSample0, appendResult25).r),
			texture(_Matcap, ((appendResult12_g7 * vec2(0.5, 0.5)) + vec2(0.5, 0.5))).r),
		0.0, 1.0));

	ALBEDO = lerpResult10.rgb;   // float3 Albedo
	METALLIC = 0.0;   // float Metallic
	ROUGHNESS = 1.0 - 0.95;   // Smoothness = 0.95 -> roughness inverse
	// Emission = 0 and Occlusion = 1 (unwritten).
	// Unity clip(Alpha - 0.5) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (Alpha < 0.5) {
		discard;
	}
}