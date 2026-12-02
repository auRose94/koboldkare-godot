// Port of Unity "TerrainBrushedDecalable" (Assets/KoboldKare/Shaders/
// TerrainBrushedDecalable.shader) — the terrain brush material: TWO full
// material sets (A/B, each with light/dark color pair + base/bump/smoothness/
// height maps) sampled in WORLD XZ space (uv = worldPos.xz * _Tiling, so brush
// strokes stay put regardless of mesh UVs), blended by a height-difference
// formula shaped by _TerrainBlendMap, then the family's decal + fresnel layer
// (UV2) with a clearcoat gloss driven by decal alpha.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// DepthNormals/Meta passes are pipeline plumbing Godot handles internally or
// ignores.
//
// LIVE branches: _CLEARCOAT (CoatMask = _DecalColorMap.a, CoatSmoothness = 0.85),
// _NORMALMAP + _NORMAL_DROPOFF_TS (tangent A/B bump blend), ASE_FOG (Godot
// applies its own environment fog).
// DEAD branches dropped: no _EMISSION (Emission = 0), no _ALPHATEST_ON (Alpha =
// 1, no clip), no _SPECULAR_SETUP (metallic workflow, Metallic = 0, Specular
// dead), _DBUFFER/LOD_FADE_CROSSFADE, TESSELLATION_ON boilerplate.
// Unity state: "Blend Off" == One Zero opaque replace + ZWrite On + Cull Back +
// opaque queue — all Godot defaults.
//
// Translation notes:
// - WORLD UV (g31): the vertex packs the LOCAL position into an interpolator;
//   the fragment runs it through ObjectToWorld and takes .xz * _Tiling. Godot:
//   local_pos varying -> (MODEL_MATRIX * vec4(local_pos, 1)).xz * _Tiling.
// - Height blend (g32, verbatim): with h = _HeightBlendSmoothing,
//     w = saturate(blendMap.r * (1/h + 1) + heightA.r * (4/h) - 1/h - heightB.r * (1/h))
//   then everything lerps between the B set and the A set by w. The per-texel
//   base-map GREEN channel multiplies each color set (baked shading).
// - Unity samples _SmoothnessB/_SmoothnessA with the BaseColorMapB/A SAMPLERS
//   (ASE sampler-sharing quirk) — irrelevant in Godot (unified samplers).
// - Normal = lerp(unpackB, unpackA, w), tangent-space -> NORMAL_MAP (engine TBN;
//   mesh tangents required).
// - Decal UV = texcoord1.xy = UV2 (family pattern; VERIFY the terrain mesh
//   carries glTF TEXCOORD_1 if decals are expected).
// - Fresnel (g6): 0.6 + pow(max(1.0 - NdotV, 0.0001), 2.0) verbatim, saturated
//   only inside the mix t (decal.a x fresnel) — same as kobold_basic.
// - Vertex stage is passthrough (vertexValue = 0, no ASE_ABSOLUTE define).
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing
//   (see emissive_basic header for the lit-template rationale).
shader_type spatial;

uniform sampler2D _TerrainBlendMap : source_color;
uniform vec4 _ColorALight = vec4(1.0, 0.9480466, 0.495283, 0.0);
uniform vec4 _ColorADark = vec4(0.05884402, 0.4811321, 0.0, 0.0);
uniform sampler2D _BaseColorMapA : source_color;
uniform sampler2D _BumpMapA : hint_normal;
uniform sampler2D _SmoothnessA;   // linear data
uniform sampler2D _Height;        // linear data ("HeightA" in Unity — property name lacks the A)
uniform vec4 _ColorBLight = vec4(1.0, 0.9480466, 0.495283, 0.0);
uniform vec4 _ColorBDark = vec4(0.05884402, 0.4811321, 0.0, 0.0);
uniform sampler2D _BaseColorMapB : source_color;
uniform sampler2D _BumpMapB : hint_normal;
uniform sampler2D _SmoothnessB;   // linear data
uniform sampler2D _HeightB;       // linear data
uniform float _Tiling = 0.1;              // Range(0.1, 10)
uniform float _HeightBlendSmoothing = 0.1;   // Range(0.1, 1)
uniform sampler2D _DecalColorMap : source_color;   // Unity default "black"

varying vec3 local_pos;   // Unity ase_texcoord8 = v.vertex (object space)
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

// UnpackNormalScale(packed, scale) per URP Packing.hlsl (scale 1 here: plain unpack).
vec3 aseUnpackNormal(vec3 packed, float scale) {
	vec3 n = packed * 2.0 - 1.0;
	n.xy *= scale;
	n.z = mix(1.0, n.z, clamp(scale, 0.0, 1.0));
	return n;
}

void vertex() {
	local_pos = VERTEX;   // o.ase_texcoord8 = v.vertex
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	// Unity frag(), lines 533-596 + SurfaceData + clearcoat + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);

	// World XZ tiling UV (g31): local position through the model matrix.
	vec2 worldUV = (MODEL_MATRIX * vec4(local_pos, 1.0)).xz * _Tiling;

	// The two material color sets (light/dark by base map .r, shaded by .g).
	vec4 tex2DNode18_g31 = texture(_BaseColorMapB, worldUV);
	vec4 lerpResult24_g31 = mix(_ColorBDark, _ColorBLight, tex2DNode18_g31.r);
	vec4 tex2DNode14_g31 = texture(_BaseColorMapA, worldUV);
	vec4 lerpResult25_g31 = mix(_ColorADark, _ColorALight, tex2DNode14_g31.r);

	// Height blend weight (g32, verbatim): blend map shaped by A/B height maps.
	float hInv = 1.0 / _HeightBlendSmoothing;
	float blendMapR = texture(_TerrainBlendMap, UV).r;
	float temp_output_36_0_g31 = clamp(
		((blendMapR * (hInv + 1.0))
		+ ((texture(_Height, worldUV).r * hInv * 4.0) - hInv))
		+ (-(texture(_HeightB, worldUV).r * hInv)), 0.0, 1.0);
	vec4 lerpResult37_g31 = mix(lerpResult24_g31 * tex2DNode18_g31.g,
		lerpResult25_g31 * tex2DNode14_g31.g, temp_output_36_0_g31);

	// Decal + fresnel (UV2, family pattern).
	vec2 texCoord2_g6 = UV2 * vec2(1.0, 1.0) + vec2(0.0, 0.0);
	vec4 tex2DNode3_g6 = texture(_DecalColorMap, texCoord2_g6);   // SAMPLE_TEXTURE2D_LOD 0
	float fresnelNdotV16_g6 = dot(worldNormal, worldViewDirection);
	float fresnelNode16_g6 = (0.6 + 1.0 * pow(max(1.0 - fresnelNdotV16_g6, 0.0001), 2.0));
	vec4 lerpResult7_g6 = mix(lerpResult37_g31, tex2DNode3_g6,
		clamp(tex2DNode3_g6.a * fresnelNode16_g6, 0.0, 1.0));

	// Normal blend + smoothness blend (same weight).
	vec3 lerpResult43_g31 = mix(
		aseUnpackNormal(texture(_BumpMapB, worldUV).rgb, 1.0),
		aseUnpackNormal(texture(_BumpMapA, worldUV).rgb, 1.0), temp_output_36_0_g31);
	vec4 lerpResult38_g31 = mix(texture(_SmoothnessB, worldUV),
		texture(_SmoothnessA, worldUV), temp_output_36_0_g31);

	ALBEDO = lerpResult7_g6.rgb;   // float3 Albedo
	NORMAL_MAP = lerpResult43_g31 * 0.5 + 0.5;   // tangent-space -> engine TBN
	METALLIC = 0.0;   // float Metallic
	ROUGHNESS = 1.0 - lerpResult38_g31.a;   // Smoothness = lerp(...).a -> roughness inverse
	CLEARCOAT = tex2DNode3_g6.a;   // CoatMask = decal alpha
	CLEARCOAT_ROUGHNESS = 1.0 - 0.85;   // CoatSmoothness = 0.85 -> roughness inverse
	// Emission = 0 and Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
}