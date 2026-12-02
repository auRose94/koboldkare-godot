// Port of Unity "KoboldBasic" (Assets/KoboldKare/Shaders/KoboldBasic.shader) —
// the avatar's basic skin/variant shader: hue/brightness/contrast/saturation
// graded base color, decal overlay gated by its alpha x a fixed fresnel
// (grazing angles show decals more), mask-map metallic/smoothness, tangent
// normal map, and a CLEARCOAT layer driven by the decal map's alpha.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// DepthNormals/Meta passes are pipeline plumbing Godot handles internally or
// ignores.
//
// LIVE branches: _CLEARCOAT (CoatMask = _DecalColorMap.a, CoatSmoothness = 0.85
// -> Godot's CLEARCOAT / CLEARCOAT_ROUGHNESS builtins, first live use in the
// family), _NORMALMAP + _NORMAL_DROPOFF_TS (scale 1), ASE_FOG (Godot applies
// its own environment fog).
// DEAD branches dropped: no _EMISSION (Emission = 0), no _ALPHATEST_ON (Alpha =
// 1), no _SPECULAR_SETUP (metallic workflow, Specular dead), no transmission/
// translucency (those live in Kobold.shader), _DBUFFER despite the include,
// TESSELLATION_ON boilerplate.
//
// Translation notes:
// - _HueBrightnessContrastSaturation is a UNITY_DEFINE_INSTANCED_PROP (each
//   kobold grades its own color without a material copy in Unity). Godot has
//   no per-node material properties (instance uniforms exist only for
//   MultiMesh), so it is a REGULAR uniform here — per-kobold grading needs
//   material instances or a runtime grading system. Documented deviation.
// - The grading (MyCustomExpression g31, verbatim): hue = 360*hsbc.r via
//   Rodrigues' rotation around the (0.57735) gray axis, contrast = hsbc.b*2,
//   brightness = hsbc.g*2-1, saturation = hsbc.a*2 toward BT.601 luma
//   (0.299/0.587/0.114), final saturate. Godot has no cross-product-with-splat
//   shortcuts but cross()/dot() are identical; the HLSL float->float3 luma splat
//   is explicit vec3(...).
// - Decal UV: Unity samples _DecalColorMap with v.texcoord1.xy = TEXCOORD1 =
//   glTF TEXCOORD_1 = Godot's UV2 builtin. VERIFY the avatar GLBs actually
//   carry the second UV channel (exporter fidelity) — with no UV2 the decals
//   sample at (0,0).
// - Fresnel (g30): 0.6 + 1.0 * pow(max(1.0 - NdotV, 0.0001), 2.0) — verbatim
//   incl. the epsilon guard; it saturates only inside the mix t (decal.a x
//   fresnel), so the fresnel term itself can exceed 1 and is clamped by that
//   saturate — same as Unity.
// - Mask map identity chain (append/break round-trip) simplified: Metallic =
//   mask.r, Smoothness = mask.a -> ROUGHNESS = 1 - a.
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Vertex stage is passthrough; uv0/world pos/normal via builtins/varying.
// - Engine-managed approximations: bakedGI / SH / vertexLighting / fog / shadow
//   plumbing (see emissive_basic header for the lit-template rationale).
shader_type spatial;

uniform vec4 _HueBrightnessContrastSaturation = vec4(0.0, 0.5, 0.5, 0.5);
uniform sampler2D _BaseColorMap : source_color;
uniform sampler2D _DecalColorMap : source_color;   // Unity default "black"
uniform sampler2D _MaskMap;   // linear data: R metallic, A smoothness
uniform sampler2D _NormalMap : hint_normal;
uniform vec4 _BaseColorMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _NormalMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MaskMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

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

// Unity MyCustomExpression1_g31 — hue/brightness/contrast/saturation grade.
vec4 hbcs_grade(vec4 hsbc, vec4 startColor) {
	float hue = 360.0 * hsbc.r;
	float brightness = hsbc.g * 2.0 - 1.0;
	float contrast = hsbc.b * 2.0;
	float saturation = hsbc.a * 2.0;
	vec4 outputColor = startColor;
	float angle = radians(hue);
	vec3 k = vec3(0.57735, 0.57735, 0.57735);
	float cosAngle = cos(angle);
	// Rodrigues' rotation formula around the gray axis.
	outputColor.rgb = clamp(outputColor.rgb * cosAngle
		+ cross(k, outputColor.rgb) * sin(angle)
		+ k * dot(k, outputColor.rgb) * (1.0 - cosAngle), vec3(0.0), vec3(1.0));
	outputColor.rgb = (outputColor.rgb - 0.5) * contrast + 0.5;
	outputColor.rgb = outputColor.rgb + brightness;
	vec3 intensity = vec3(dot(outputColor.rgb, vec3(0.299, 0.587, 0.114)));
	outputColor.rgb = mix(intensity, outputColor.rgb, saturation);
	return clamp(outputColor, vec4(0.0), vec4(1.0));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	// Unity frag(), lines 521-548 + SurfaceData + clearcoat (563-566) + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);
	vec2 uv_BaseColorMap = UV * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
	vec4 hsbc1_g31 = _HueBrightnessContrastSaturation;
	vec4 startColor1_g31 = texture(_BaseColorMap, uv_BaseColorMap);
	vec4 localMyCustomExpression1_g31 = hbcs_grade(hsbc1_g31, startColor1_g31);
	vec2 texCoord2_g30 = UV2 * vec2(1.0, 1.0) + vec2(0.0, 0.0);   // Unity texcoord1.xy
	vec4 tex2DNode3_g30 = texture(_DecalColorMap, texCoord2_g30);   // tex2Dlod lod 0
	float fresnelNdotV16_g30 = dot(worldNormal, worldViewDirection);
	float fresnelNode16_g30 = (0.6 + 1.0 * pow(max(1.0 - fresnelNdotV16_g30, 0.0001), 2.0));
	vec4 lerpResult7_g30 = mix(localMyCustomExpression1_g31, tex2DNode3_g30,
		clamp(tex2DNode3_g30.a * fresnelNode16_g30, 0.0, 1.0));
	vec2 uv_NormalMap = UV * _NormalMap_ST.xy + _NormalMap_ST.zw;
	vec2 uv_MaskMap = UV * _MaskMap_ST.xy + _MaskMap_ST.zw;
	vec4 tex2DNode16 = texture(_MaskMap, uv_MaskMap);

	ALBEDO = lerpResult7_g30.rgb;   // float3 Albedo
	NORMAL_MAP = texture(_NormalMap, uv_NormalMap).rgb;   // UnpackNormalScale(tex, 1.0)
	METALLIC = tex2DNode16.r;   // float Metallic (break75.x identity chain simplified)
	ROUGHNESS = 1.0 - tex2DNode16.a;   // Smoothness = break75.w -> roughness inverse
	CLEARCOAT = tex2DNode3_g30.a;   // CoatMask (Unity saturates on assignment)
	CLEARCOAT_ROUGHNESS = 1.0 - 0.85;   // CoatSmoothness = 0.85 -> roughness inverse
	// Emission = 0 and Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
}