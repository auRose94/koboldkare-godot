// Port of Unity "MappedDecalable" (Assets/KoboldKare/Shaders/MappedDecalable.shader)
// — the family's plainest decal PBR: base map x _Color, decal overlay at UV2
// gated by its alpha x the fixed fresnel (grazing angles show decals more),
// metallic-gloss and occlusion maps scaled by scalar _Metallic/_Smoothness,
// tangent normal map, clearcoat from decal alpha — and uniquely, the DECAL ALSO
// DRIVES THE CUTOUT: Alpha = lerp(base.a, decal.a, decal.a x fresnel), clipped
// at 0.5.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// DepthNormals/Meta passes are pipeline plumbing Godot handles internally or
// ignores.
//
// LIVE branches: _ALPHATEST_ON (clip(Alpha - 0.5) -> ALPHA_SCISSOR_THRESHOLD),
// _CLEARCOAT (CoatMask = _DecalColorMap.a, CoatSmoothness = 0.85), _NORMALMAP +
// _NORMAL_DROPOFF_TS (scale 1), ASE_FOG (Godot applies its own environment fog).
// DEAD branches dropped: no _EMISSION (Emission = 0), no _SPECULAR_SETUP
// (metallic workflow, Specular dead), transmission/translucency/refraction/
// clearcoat-mask-scalars, _DBUFFER, LOD_FADE_CROSSFADE, tessellation boilerplate.
//
// Translation notes:
// - Unity samples every data map (gloss/occlusion/bump) through the BaseMap
//   SAMPLER (ASE sampler-sharing quirk) — a no-op under Godot's unified samplers.
// - append/break identity chains simplified: Metallic = gloss.r * _Metallic,
//   Smoothness = gloss.a * _Smoothness, Occlusion = occlusionMap.r -> Godot AO.
// - Alpha = decal-lerped alpha (see summary), clip 0.5 -> ALPHA_SCISSOR_THRESHOLD;
//   values == 0.5 survive exactly like Unity's clip().
// - Decal UV = texcoord1.xy = glTF TEXCOORD_1 = Godot UV2 (family pattern).
// - Fresnel: 0.6 + pow(max(1.0 - NdotV, 0.0001), 2.0) verbatim; saturated only
//   inside the mix t.
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Vertex stage is passthrough (vertexValue = 0, no ASE_ABSOLUTE define).
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing
//   (see emissive_basic header for the lit-template rationale).
shader_type spatial;

uniform sampler2D _BaseMap : source_color;
uniform sampler2D _DecalColorMap : source_color;   // Unity default "black"
uniform sampler2D _MetallicGlossMap;   // linear data: R metallic, A smoothness
uniform sampler2D _OcclusionMap;   // linear data: R occlusion
uniform sampler2D _BumpMap : hint_normal;
uniform float _Smoothness = 1.0;   // Range(0, 1)
uniform vec4 _Color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float _Metallic = 0.0;     // Range(0, 1)
uniform vec4 _BaseMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

varying vec3 world_pos;
varying vec3 world_normal;

// URP SafeNormalize — zero-length input returns zero.
vec3 safeNormalize(vec3 v) {
	float l = length(v);
	if (l > 0.000001) {
		return v / l;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	// Unity frag(), lines 505-547 + clip (560-562) + SurfaceData + clearcoat
	// (573-576) + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);
	vec2 uv_BaseMap = UV * _BaseMap_ST.xy + _BaseMap_ST.zw;
	vec2 texCoord2_g2 = UV2 * vec2(1.0, 1.0) + vec2(0.0, 0.0);   // Unity texcoord1.xy
	vec4 tex2DNode3_g2 = texture(_DecalColorMap, texCoord2_g2);   // SAMPLE_TEXTURE2D_LOD 0
	float fresnelNdotV16_g2 = dot(worldNormal, worldViewDirection);
	float fresnelNode16_g2 = (0.6 + 1.0 * pow(max(1.0 - fresnelNdotV16_g2, 0.0001), 2.0));
	vec4 lerpResult7_g2 = mix((texture(_BaseMap, uv_BaseMap) * _Color), tex2DNode3_g2,
		clamp(tex2DNode3_g2.a * fresnelNode16_g2, 0.0, 1.0));
	vec4 tex2DNode8 = texture(_MetallicGlossMap, uv_BaseMap);

	ALBEDO = lerpResult7_g2.rgb;   // float3 Albedo
	NORMAL_MAP = texture(_BumpMap, uv_BaseMap).rgb;   // UnpackNormalScale(tex, 1.0)
	METALLIC = tex2DNode8.r * _Metallic;   // float Metallic (break73.x)
	ROUGHNESS = 1.0 - tex2DNode8.a * _Smoothness;   // Smoothness = break73.w -> roughness inverse
	AO = texture(_OcclusionMap, uv_BaseMap).r;   // float Occlusion
	CLEARCOAT = tex2DNode3_g2.a;   // CoatMask = decal alpha
	CLEARCOAT_ROUGHNESS = 1.0 - 0.85;   // CoatSmoothness = 0.85 -> roughness inverse
	// Unity clip(Alpha - 0.5) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (lerpResult7_g2.a < 0.5) {
		discard;
	}
}