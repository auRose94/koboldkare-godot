// Port of Unity "Rock" (Assets/KoboldKare/Shaders/Rock.shader) — triplanar
// rock material: base color / normal / metallic-gloss all projected by WORLD
// NORMAL-weighted triplanar (no UVs needed), an edge-data map whitens the
// surface toward white and lifts smoothness (cracked/chipped edges), the
// family's decal + fresnel layer at UV2 with clearcoat, plus a scalar
// _Emissive multiplier on the base triplanar as emission.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// DepthNormals/Meta passes are pipeline plumbing Godot handles internally or
// ignores.
//
// LIVE branches: _EMISSION, _CLEARCOAT (CoatMask = _DecalColorMap.a,
// CoatSmoothness = 0.85), _NORMALMAP + _NORMAL_DROPOFF_TS, ASE_FOG (Godot
// applies its own environment fog).
// DEAD branches dropped: no _ALPHATEST_ON (Alpha = 1, no clip), no
// _SPECULAR_SETUP (metallic workflow, Specular dead), _DBUFFER,
// LOD_FADE_CROSSFADE, tessellation boilerplate.
//
// Translation notes:
// - Triplanar (ASE helpers extracted VERBATIM from source lines 308-367):
//   projNormal = pow(abs(worldNormal), falloff) normalized to sum 1, three
//   world-axis samples (zy/xz/xy planes, sign-flipped to avoid mirrored
//   projection), weighted sum. falloff = 1.0 at every call site.
//   The NORMAL variant reconstructs a WORLD-space normal per axis
//   (unpacked.xy x sign + the other two world-normal components, axis
//   swizzled), then blends and normalizes; the result goes through
//   worldToTangent (mul(TBN-rows, v) = transpose(TBN) * v) to become
//   tangent-space -> Godot NORMAL_MAP. Godot's world TBN is rebuilt from the
//   VIEW-space TANGENT/BINORMAL/NORMAL builtins: mat3(INV_VIEW_MATRIX) *
//   mat3(T, B, N) (columns), then transposed — orthonormal assumption matches
//   Unity's GetVertexNormalInputs.
// - The edge path: temp_output_24_0 = data.r * _EdgeStrength (raw remap, t
//   stays UNSATURATED in both mixes — naturally bounded since both factors are
//   0..1), lerp(baseTriplanar, white, edge) for albedo and
//   lerp(pow(abs(1-gloss.a), _SmoothPower), 1.0, edge) for smoothness.
// - Emission = baseTriplanar * _Emissive (scalar multiplier, Range 0-40).
// - Metallic = gloss-triplanar R; Smoothness = the shaped gloss alpha ->
//   ROUGHNESS inverse. Occlusion = 1 (unwritten).
// - Decal UV = texcoord1.xy = glTF TEXCOORD_1 = Godot UV2 (family pattern);
//   fresnel 0.6 + pow(max(1.0 - NdotV, 0.0001), 2.0) verbatim.
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Vertex stage is passthrough (no ASE_ABSOLUTE define).
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing
//   (see emissive_basic header for the lit-template rationale).
shader_type spatial;

uniform sampler2D _Data;   // linear data: R edge whitening driver (uv0 x _Data_ST)
uniform sampler2D _DecalColorMap : source_color;   // Unity default "black"
uniform float _RockTiling = 0.1;   // Range(0.01, 2)
uniform sampler2D _BaseColorMapRock : source_color;
uniform sampler2D _Normal : hint_normal;
uniform sampler2D _MetallicGloss;   // linear data: R metallic, A gloss
uniform float _EdgeStrength = 0.0;   // Range(0, 1)
uniform float _SmoothPower = 1.0;    // Range(0, 4)
uniform vec4 _BaseColor = vec4(0.0, 0.0, 0.0, 0.0);
uniform float _Emissive = 0.0;       // Range(0, 40)
uniform vec4 _Data_ST = vec4(1.0, 1.0, 0.0, 0.0);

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

// ASE TriplanarSampling52/51 (source lines 308-321 / 335-348, verbatim).
vec4 triplanar_sample(sampler2D tex, vec3 worldPos, vec3 worldNormal, float falloff, vec2 tiling) {
	vec3 projNormal = pow(abs(worldNormal), vec3(falloff));
	projNormal /= (projNormal.x + projNormal.y + projNormal.z) + 0.00001;
	vec3 nsign = sign(worldNormal);
	vec4 xNorm = texture(tex, tiling * worldPos.zy * vec2(nsign.x, 1.0));
	vec4 yNorm = texture(tex, tiling * worldPos.xz * vec2(nsign.y, 1.0));
	vec4 zNorm = texture(tex, tiling * worldPos.xy * vec2(-nsign.z, 1.0));
	return xNorm * projNormal.x + yNorm * projNormal.y + zNorm * projNormal.z;
}

// ASE TriplanarSampling53 — world-space normal reconstruction (source lines
// 322-334, verbatim; UnpackNormalScale at scale 1 inlined as *2-1).
vec3 triplanar_normal(sampler2D tex, vec3 worldPos, vec3 worldNormal, float falloff, vec2 tiling) {
	vec3 projNormal = pow(abs(worldNormal), vec3(falloff));
	projNormal /= (projNormal.x + projNormal.y + projNormal.z) + 0.00001;
	vec3 nsign = sign(worldNormal);
	vec4 xNorm = texture(tex, tiling * worldPos.zy * vec2(nsign.x, 1.0));
	vec4 yNorm = texture(tex, tiling * worldPos.xz * vec2(nsign.y, 1.0));
	vec4 zNorm = texture(tex, tiling * worldPos.xy * vec2(-nsign.z, 1.0));
	vec2 xu = xNorm.rg * 2.0 - 1.0;
	vec2 yu = yNorm.rg * 2.0 - 1.0;
	vec2 zu = zNorm.rg * 2.0 - 1.0;
	xNorm.xyz = vec3(xu * vec2(nsign.x, 1.0) + worldNormal.zy, worldNormal.x).zyx;
	yNorm.xyz = vec3(yu * vec2(nsign.y, 1.0) + worldNormal.xz, worldNormal.y).xzy;
	zNorm.xyz = vec3(zu * vec2(-nsign.z, 1.0) + worldNormal.xy, worldNormal.z).xyz;
	return normalize(xNorm.xyz * projNormal.x + yNorm.xyz * projNormal.y + zNorm.xyz * projNormal.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	// Unity frag(), lines 549-607 + SurfaceData + clearcoat + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);
	vec2 tiling = vec2(_RockTiling);

	vec4 triplanar52 = triplanar_sample(_BaseColorMapRock, world_pos, worldNormal, 1.0, tiling);
	vec4 temp_output_60_0 = (_BaseColor * triplanar52);
	vec4 color23 = vec4(1.0, 1.0, 1.0, 0.0);   // constant in both gamma paths
	vec2 uv_Data = UV * _Data_ST.xy + _Data_ST.zw;
	float temp_output_24_0 = (0.0 + (texture(_Data, uv_Data).r - 0.0) * (_EdgeStrength - 0.0) / (1.0 - 0.0));
	vec4 lerpResult22 = mix(temp_output_60_0, color23, temp_output_24_0);
	vec2 texCoord2_g62 = UV2 * vec2(1.0, 1.0) + vec2(0.0, 0.0);   // Unity texcoord1.xy
	vec4 tex2DNode3_g62 = texture(_DecalColorMap, texCoord2_g62);   // SAMPLE_TEXTURE2D_LOD 0
	float fresnelNdotV16_g62 = dot(worldNormal, worldViewDirection);
	float fresnelNode16_g62 = (0.6 + 1.0 * pow(max(1.0 - fresnelNdotV16_g62, 0.0001), 2.0));
	vec4 lerpResult7_g62 = mix(lerpResult22, tex2DNode3_g62,
		clamp(tex2DNode3_g62.a * fresnelNode16_g62, 0.0, 1.0));

	vec3 triplanar53 = triplanar_normal(_Normal, world_pos, worldNormal, 1.0, tiling);
	// mul(worldToTangent rows, v) == transpose(worldTBN) * v — world TBN rebuilt
	// from Godot's view-space T/B/N builtins.
	mat3 worldTBN = mat3(INV_VIEW_MATRIX) * mat3(TANGENT, BINORMAL, NORMAL);
	vec3 tanTriplanarNormal53 = transpose(worldTBN) * triplanar53;

	vec4 triplanar51 = triplanar_sample(_MetallicGloss, world_pos, worldNormal, 1.0, tiling);
	float lerpResult26 = mix(pow(abs(1.0 - triplanar51.w), _SmoothPower), color23.r, temp_output_24_0);
	vec4 appendResult65 = vec4(triplanar51.xyz, lerpResult26);

	ALBEDO = lerpResult7_g62.rgb;   // float3 Albedo
	NORMAL_MAP = tanTriplanarNormal53 * 0.5 + 0.5;   // tangent-space -> engine TBN
	EMISSION = (temp_output_60_0 * _Emissive).rgb;   // float3 Emission
	METALLIC = appendResult65.x;   // float Metallic (gloss triplanar R)
	ROUGHNESS = 1.0 - appendResult65.w;   // Smoothness -> roughness inverse
	CLEARCOAT = tex2DNode3_g62.a;   // CoatMask = decal alpha
	CLEARCOAT_ROUGHNESS = 1.0 - 0.85;   // CoatSmoothness = 0.85 -> roughness inverse
	// Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
}