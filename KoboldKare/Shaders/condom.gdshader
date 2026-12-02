// Port of Unity "Condom" (Assets/KoboldKare/Shaders/Condom.shader) — glossy
// latex with a Fresnel rim tint: at grazing angles the albedo lerps from the
// base texture toward _Color (the purple latex hue), powered by _Bias/_Scale/
// _Power. Metallic from the mask map, tangent normal map, no emission, no cutout.
//
// The "rim" here is a GRAPH-level Fresnel tint, not URP's transmission branch
// (no _TRANSMISSION_ASE/_TRANSLUCENCY_ASE/_EMISSION defines — those are dead
// in every shader of this family). The see-through-at-the-edge look comes from
// the bright rim color, not engine translucency.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// Meta passes are pipeline plumbing Godot handles internally or ignores.
//
// LIVE branches: _NORMALMAP + _NORMAL_DROPOFF_TS (tangent bump, scale 1),
// ASE_FOG (Godot applies its own environment fog).
// DEAD branches dropped: no _EMISSION (Emission output = 0), no _ALPHATEST_ON
// (Alpha = 1, no clip), no _SPECULAR_SETUP (metallic workflow, Specular dead),
// transmission/translucency/refraction/clearcoat/dbuffer, LOD_FADE_CROSSFADE.
//
// Translation notes:
// - Fresnel KEPT UNSATURATED (Unity lines 500-501): fresnel = _Bias + _Scale *
//   pow(1.0 - dot(worldNormal, viewDir), _Power) — no saturate, so _Scale > 1
//   makes the lerp EXTRAPOLATE past _Color. Godot's mix() extrapolates the same
//   way — the over-bright rim behavior is preserved verbatim.
// - WorldViewDirection goes through URP SafeNormalize (zero-guard helper; returns
//   zero for zero-length input, same as the URP epsilon divisor).
// - World normal via a varying (MODEL_NORMAL_MATRIX * NORMAL, then normalized —
//   Unity's TransformObjectToWorldNormal + normalize(tSpace0.xyz)).
// - Metallic workflow: Metallic = _MaskMap.r (linear data map). Smoothness = 0.5
//   -> ROUGHNESS = 0.5. Emission = 0 (unwritten). Alpha = 1 (no clip).
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Vertex stage is passthrough (vertexValue = 0); uv0/world pos via
//   builtins/varying.
// - Engine-managed approximations: bakedGI / SH sampling / vertexLighting / fog /
//   shadow plumbing (see emissive_basic header for the full lit-template rationale).
shader_type spatial;

uniform vec4 _Color = vec4(0.4918128, 0.2593895, 0.6320754, 1.0);
uniform float _Bias = 0.0;
uniform float _Scale = 1.0;
uniform float _Power = 5.0;
uniform sampler2D _MainTex : source_color;
uniform sampler2D _NormalMap : hint_normal;
uniform sampler2D _MaskMap;   // linear data: R metallic
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _NormalMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MaskMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

varying vec3 world_pos;
varying vec3 world_normal;

// URP SafeNormalize — zero-length input returns zero (epsilon-divisor behavior).
vec3 safeNormalize(vec3 v) {
	float l = length(v);
	if (l > 0.000001) {
		return v / l;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;   // TransformObjectToWorldNormal
}

void fragment() {
	// Unity frag(), lines 499-517 + SurfaceData assembly + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);
	vec2 uv_MainTex = UV * _MainTex_ST.xy + _MainTex_ST.zw;
	float fresnelNdotV21 = dot(worldNormal, worldViewDirection);
	float fresnelNode21 = (_Bias + _Scale * pow(1.0 - fresnelNdotV21, _Power));
	vec4 lerpResult25 = mix(texture(_MainTex, uv_MainTex), _Color, fresnelNode21);
	vec2 uv_NormalMap = UV * _NormalMap_ST.xy + _NormalMap_ST.zw;
	vec2 uv_MaskMap = UV * _MaskMap_ST.xy + _MaskMap_ST.zw;

	ALBEDO = lerpResult25.rgb;   // float3 Albedo
	NORMAL_MAP = texture(_NormalMap, uv_NormalMap).rgb;   // UnpackNormalScale(tex, 1.0)
	METALLIC = texture(_MaskMap, uv_MaskMap).r;   // float Metallic
	ROUGHNESS = 1.0 - 0.5;   // Smoothness = 0.5 -> roughness inverse
	// Emission = 0 and Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
}