// Port of Unity "Kobold" (Assets/KoboldKare/Shaders/Kobold.shader) — THE avatar
// skin shader: penetration-deformation vertex displacement (PenetrationTech via
// penetration_deform.gdshaderinc, gated by vertex color GREEN), softbody jiggle
// (color RED blend, _JiggleInfos), detail overlay + HBCS grade, decal + fresnel
// layer, thickness-driven skin translucency (_TRANSMISSION_ASE/_TRANSLUCENCY_ASE
// LIVE — the only shader in the family with them), clearcoat decal gloss, and
// first-person HEAD SECTIONING (_Head blends vertex alpha toward decal alpha,
// then a 0.5 alpha clip makes the head vanish for the FP camera).
//
// Scope: Forward pass only. ShadowCaster/DepthNormals use AlphaClipThresholdShadow
// = 0.0 in Unity (only fully-transparent texels carve shadows) vs the 0.5 main
// cutout — Godot's shadow pass reuses this shader's scissor threshold (0.5), a
// minor documented deviation.
//
// LIVE branches: _ALPHATEST_ON (clip 0.5 -> ALPHA_SCISSOR_THRESHOLD), _EMISSION
// defined but Emission output = 0 -> unwritten, _CLEARCOAT, _NORMALMAP +
// _NORMAL_DROPOFF_TS, ASE_FOG (Godot env fog), _TRANSMISSION_ASE +
// _TRANSLUCENCY_ASE (see BACKLIGHT note), _ALPHATEST_SHADOW_ON (see scope note).
// DEAD branches dropped: TESSELLATION_ON boilerplate, _DBUFFER, LOD_FADE_CROSSFADE.
//
// VERTEX (Unity lines 365-407, ASE_ABSOLUTE_VERTEX_POS IS DEFINED -> replace):
//   deformed = GetDeformationFromPenetrators(ObjectToWorld * vertex, TEXCOORD2
//     holeT, _CompressibleDistance, _Smoothness)   [penetration_deform.gdshaderinc]
//   gated = _PENETRATION_DEFORMATION_ON ? WorldToObject * deformed : vertex
//   blended = lerp(vertex, gated, COLOR.g)
//   VERTEX = softbodyOffset(COLOR.r, blended) + blended      [replaces the vertex]
//
// Translation notes:
// - TEXCOORD2 (the editor-baked holeT UV) has NO Godot builtin (UV2 is glTF
//   TEXCOORD_1): this port reads UV2 — matching penetration_deform_reference —
//   so the avatar exporter MUST carry Unity's uv2/TEXCOORD_2 data in glTF
//   TEXCOORD_1. VERIFY the avatar GLBs before trusting deformation.
// - _PENETRATION_DEFORMATION toggle -> uniform float + if() (Godot has no
//   per-material shader keywords); with default 0 the branch is inert, and the
//   include's zeroed uniforms make it return the undeformed position anyway.
// - _PENETRATION_DEFORMATION_DETAIL_ON is NOT defined (Unity default off); to
//   enable, add `#define _PENETRATION_DEFORMATION_DETAIL_ON` before the include.
// - Transmission + Translucency are the SAME color here:
//     (1 - decalAlpha) * (1 - thickness) * _SubsurfaceColor   [thin skin glows]
//   The Unity tail adds per-light transmission (max(0,-NdotL) shaped) plus a
//   view-dependent scattering term (pow(VdotL, _TransScattering)). Godot's
//   BACKLIGHT builtin is the per-light, faces-away-lit approximation -> this
//   port sets BACKLIGHT = Albedo * T and leaves _TransStrength/_TransNormal/
//   _TransScattering/_TransDirect/_TransAmbient/_TransShadow/_TransmissionShadow
//   carried-but-inert: the view-dependent term is not expressible without
//   overriding Godot's light() (which would forfeit the base PBR model).
//   Honest approximation; revisit if skin translucency reads wrong in-game.
// - Instanced props (HBCS, map STs, _Head) -> regular uniforms (no per-node
//   material props in Godot; per-kobold variation needs material instances).
//   _Head: runtime sets 1 for the first-person body copy / 0 otherwise.
// - Detail overlay is a per-channel OVERLAY blend (dest > 0.5 branch) masked by
//   _DetailMaskMap.a toward _DetailAlpha, then HBCS-graded (same Rodrigues
//   grade as kobold_basic), then the decal/fresnel layer from kobold_basic.
// - _BoobLerp rewrites mask.g, which is then never read (dead Unity data) —
//   not ported; noted for parity.
// - Normal = BlendNormal(detail, base) -> NORMAL_MAP (engine TBN; mesh tangents
//   required). BlendNormal = normalize((a+b)*0.5); UnpackNormalScale semantics
//   per URP Packing.hlsl (detail uses lerp(0,_DetailNormalScale,mask.a)).
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing
//   (see emissive_basic header for the lit-template rationale).
shader_type spatial;

#include "penetration_deform.gdshaderinc"

uniform float _PenetrationDeformation = 0.0;   // Unity [Toggle(_PENETRATION_DEFORMATION_ON)] default 0
uniform vec4 _HueBrightnessContrastSaturation = vec4(0.0, 0.5, 0.5, 0.5);
uniform sampler2D _BaseColorMap : source_color;
uniform sampler2D _DecalColorMap : source_color;   // Unity default "black"
uniform sampler2D _MaskMap;   // linear data: R metallic, A smoothness
uniform sampler2D _NormalMap : hint_normal;
uniform sampler2D _DetailNormalMap : hint_normal;
uniform sampler2D _DetailMaskMap;   // linear data: A = detail mask
uniform sampler2D _ThicknessMap;    // linear data: 1 = thick (no transmission)
uniform float _Head = 1.0;          // Range(0, 1) — FP head-sectioning
uniform vec4 _SubsurfaceColor = vec4(0.8396226, 0.6059541, 0.6059541, 1.0);
uniform float _BoobLerp = 0.0;      // Range(0, 1) — dead data in Unity too (see header)
uniform float _DetailTiling = 3.0;  // Range(0, 10)
uniform float _DetailAlpha = 1.0;   // Range(0, 1)
uniform float _CompressibleDistance = 0.0;   // Range(0, 1) — feeds the deformation
uniform float _DetailNormalScale = 1.0;      // Range(0, 3)
uniform float _Smoothness = 0.0;    // Range(0, 10) — feeds the deformation, NOT material smoothness
// Translucency params — carried for parity, INERT under the BACKLIGHT
// approximation (see header). Unity defaults:
uniform float _TransmissionShadow = 0.5;
uniform float _TransStrength = 1.0;
uniform float _TransNormal = 0.5;
uniform float _TransScattering = 2.0;
uniform float _TransDirect = 0.9;
uniform float _TransAmbient = 0.1;
uniform float _TransShadow = 0.5;
// Softbody verlet poses (pairs of target.xyz+radius / verlet.xyz+blend) — fed by
// the jiggle system like Unity's property block.
uniform vec4 _JiggleInfos[16];
uniform vec4 _BaseColorMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _NormalMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MaskMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _ThicknessMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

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

// Unity MyCustomExpression1_g34 — hue/brightness/contrast/saturation grade
// (identical to kobold_basic's).
vec4 hbcs_grade(vec4 hsbc, vec4 startColor) {
	float hue = 360.0 * hsbc.r;
	float brightness = hsbc.g * 2.0 - 1.0;
	float contrast = hsbc.b * 2.0;
	float saturation = hsbc.a * 2.0;
	vec4 outputColor = startColor;
	float angle = radians(hue);
	vec3 k = vec3(0.57735, 0.57735, 0.57735);
	float cosAngle = cos(angle);
	outputColor.rgb = clamp(outputColor.rgb * cosAngle
		+ cross(k, outputColor.rgb) * sin(angle)
		+ k * dot(k, outputColor.rgb) * (1.0 - cosAngle), vec3(0.0), vec3(1.0));
	outputColor.rgb = (outputColor.rgb - 0.5) * contrast + 0.5;
	outputColor.rgb = outputColor.rgb + brightness;
	vec3 intensity = vec3(dot(outputColor.rgb, vec3(0.299, 0.587, 0.114)));
	outputColor.rgb = mix(intensity, outputColor.rgb, saturation);
	return clamp(outputColor, vec4(0.0), vec4(1.0));
}

// UnpackNormalScale(packed, scale) per URP Packing.hlsl.
vec3 aseUnpackNormal(vec3 packed, float scale) {
	vec3 n = packed * 2.0 - 1.0;
	n.xy *= scale;
	n.z = mix(1.0, n.z, clamp(scale, 0.0, 1.0));
	return n;
}

// ASE BlendNormal.
vec3 aseBlendNormal(vec3 a, vec3 b) {
	return normalize((a + b) * 0.5);
}

void vertex() {
	// Unity VertexFunction(), lines 365-407.
	float blend3_g38 = COLOR.r;   // Unity length(v.ase_color.r) — scalar length == abs
	vec3 worldPosition8_g37 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 uv28_g37 = vec4(UV2, 0.0, 0.0);   // v.texcoord2 — the baked holeT (see header caveat)
	vec3 deformedPosition8_g37 = vec3(0.0, 0.0, 0.0);
	GetDeformationFromPenetrators_float(worldPosition8_g37, uv28_g37,
		_CompressibleDistance, _Smoothness, deformedPosition8_g37);
	vec3 staticSwitch24_g37 = VERTEX;
	if (_PenetrationDeformation > 0.5) {
		staticSwitch24_g37 = (inverse(MODEL_MATRIX) * vec4(deformedPosition8_g37, 1.0)).xyz;
	}
	vec3 lerpResult85 = mix(VERTEX, staticSwitch24_g37, COLOR.g);
	// Softbody jiggle on the blended position (color RED blend).
	vec3 vertexOffset = vec3(0.0, 0.0, 0.0);
	for (int i = 0; i < 8; i++) {
		vec4 targetPosePositionRadius = _JiggleInfos[i * 2];
		vec4 verletPositionBlend = _JiggleInfos[i * 2 + 1];
		vec3 movement = verletPositionBlend.xyz - targetPosePositionRadius.xyz;
		float dist = distance(lerpResult85, targetPosePositionRadius.xyz);
		float multi = 1.0 - smoothstep(0.0, targetPosePositionRadius.w, dist);
		vertexOffset += movement * multi * verletPositionBlend.w * blend3_g38;
	}
	// ASE_ABSOLUTE_VERTEX_POS IS defined -> the vertex is REPLACED.
	VERTEX = vertexOffset + lerpResult85;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;   // TransformObjectToWorldNormal
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Unity frag(), lines 599-668 + clip (676-678) + SurfaceData + clearcoat
	// (745-751) + UniversalFragmentPBR + the LIVE transmission/translucency tail.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);

	// Detail overlay (per-channel OVERLAY blend masked by detail alpha) + HBCS.
	vec2 texCoord104 = UV * vec2(_DetailTiling) + vec2(0.0, 0.0);
	vec2 uv_BaseColorMap = UV * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
	vec4 blendOpDest106 = texture(_BaseColorMap, uv_BaseColorMap);
	vec4 tex2DNode113 = texture(_DetailMaskMap, UV);
	float lerpResult109 = mix(0.0, _DetailAlpha, tex2DNode113.a);
	vec4 blendOpSrc106 = vec4(texture(_DetailMaskMap, texCoord104).rgb, 1.0);
	vec4 overlayHi = 1.0 - 2.0 * (1.0 - blendOpDest106) * (1.0 - blendOpSrc106);
	vec4 overlayLo = 2.0 * blendOpDest106 * blendOpSrc106;
	vec4 overlayMask = vec4(greaterThan(blendOpDest106, vec4(0.5)));
	vec4 lerpBlendMode106 = mix(overlayLo, overlayHi, overlayMask);
	vec4 startColor1_g34 = clamp(lerpBlendMode106, vec4(0.0), vec4(1.0));
	vec4 localMyCustomExpression1_g34 = hbcs_grade(_HueBrightnessContrastSaturation, startColor1_g34);

	// Decal + fresnel layer (texcoord1 = UV2).
	vec4 tex2DNode3_g36 = texture(_DecalColorMap, UV2);   // tex2Dlod lod 0
	float fresnelNdotV16_g36 = dot(worldNormal, worldViewDirection);
	float fresnelNode16_g36 = (0.6 + 1.0 * pow(max(1.0 - fresnelNdotV16_g36, 0.0001), 2.0));
	vec4 lerpResult7_g36 = mix(localMyCustomExpression1_g34, tex2DNode3_g36,
		clamp(tex2DNode3_g36.a * fresnelNode16_g36, 0.0, 1.0));

	// HEAD SECTIONING: alpha = lerp(vertexColor.a, decal.a, _Head), clipped at 0.5.
	float lerpResult44 = mix(COLOR.a, lerpResult7_g36.a, _Head);
	float temp_output_70_0 = clamp(lerpResult44, 0.0, 1.0);

	// Detail normal (mask.a-scaled unpack) blended over the base normal.
	float lerpResult108 = mix(0.0, _DetailNormalScale, tex2DNode113.a);
	vec3 unpack101 = aseUnpackNormal(texture(_DetailNormalMap, texCoord104).rgb, lerpResult108);
	vec2 uv_NormalMap = UV * _NormalMap_ST.xy + _NormalMap_ST.zw;
	vec2 uv_MaskMap = UV * _MaskMap_ST.xy + _MaskMap_ST.zw;
	vec4 tex2DNode16 = texture(_MaskMap, uv_MaskMap);
	// _BoobLerp rewrites mask.g (occlusion slot) which is then never read — dead
	// Unity data, not ported.
	vec2 uv_ThicknessMap = UV * _ThicknessMap_ST.xy + _ThicknessMap_ST.zw;
	float temp_output_99_20 = tex2DNode3_g36.a;
	vec4 temp_output_97_0 = ((1.0 - temp_output_99_20)
		* ((1.0 - texture(_ThicknessMap, uv_ThicknessMap)) * _SubsurfaceColor));

	ALBEDO = lerpResult7_g36.rgb;   // float3 Albedo
	NORMAL_MAP = aseBlendNormal(unpack101,
		aseUnpackNormal(texture(_NormalMap, uv_NormalMap).rgb, 1.0)) * 0.5 + 0.5;
	METALLIC = tex2DNode16.r;   // float Metallic (break75.x)
	ROUGHNESS = 1.0 - tex2DNode16.a;   // Smoothness = break75.w -> roughness inverse
	CLEARCOAT = temp_output_99_20;   // CoatMask = decal alpha
	CLEARCOAT_ROUGHNESS = 1.0 - 0.85;   // CoatSmoothness = 0.85 -> roughness inverse
	BACKLIGHT = lerpResult7_g36.rgb * temp_output_97_0.rgb;   // transmission+translucency folded (see header)
	// Emission = 0 and Occlusion = 1 (unwritten).
	ALPHA = temp_output_70_0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;   // clip(Alpha - 0.5) under _ALPHATEST_ON
}