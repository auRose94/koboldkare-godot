// Port of Unity "Dick" (Assets/KoboldKare/Shaders/Dick.shader) — the PENETRATOR
// side of PenetrationTech: the mesh is expressed in "dick space" (a basis built
// from the runtime-fed _DickRoot/Right/Up/ForwardWorld vectors), squash-stretch
// corrected around the hole distance, soft-clipped to the _StartClip/_EndClip
// region, then BENT ALONG THE CATMULL SPLINE by the penetration_deform include's
// ToCatmullRomSpace_float (positions, normals AND tangents), converted back to
// object space, and gated by vertex color RED. ASE_ABSOLUTE mode (vertex
// replaced). HBCS-graded base map, no-fresnel decal lerp, clearcoat decal gloss,
// and the shaft's alpha dissolve outside the clip region.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly pass the same vertex chain
// in Unity — Godot's shadow pass runs this vertex() too, matching.
//
// LIVE branches: _ALPHATEST_ON (clip at 0.01 — nearly everything survives; the
// dissolve comes from Alpha itself: lerp(1, clipFactor, COLOR.r)), _CLEARCOAT,
// _NORMALMAP + _NORMAL_DROPOFF_TS, ASE_FOG (Godot env fog),
// ASE_ABSOLUTE_VERTEX_POS (vertex REPLACED — 6 passes in the source).
// DEAD branches dropped: no _EMISSION, no _SPECULAR_SETUP (metallic workflow),
// transmission/translucency/refraction, _DBUFFER, LOD_FADE_CROSSFADE
// (note: this Unity file's frag re-enables LOD dithering unconditionally — a
// Unity quirk that does nothing without the keyword), tessellation boilerplate.
//
// Translation notes:
// - ChangeOfBasis9_g722 builds a basis with ROWS = right/up/forward; mul(M, v)
//   == vec3(dot(right,v), dot(up,v), dot(forward,v)) — expressed directly as
//   change_of_basis()/change_of_basis_T() helpers (row-major Unity vs Godot's
//   column-construction).
// - Squash-stretch: z is scaled by _SquashStretchCorrection; xy squeezed by 1/SSC
//   between smoothstep(0, half) and the INVERTED smoothstep(_DistanceToHole,
//   half) — min() picks the tighter; past the hole distance, z shifts by
//   _DistanceToHole - (_DickWorldLength * (_DistanceToHole / (SSC*_DickWorldLength)))
//   (the length-preservation term, verbatim incl. the cancellation).
// - Clip factor: 1 - saturate(-(start-fwdDot)*10) * saturate(-(fwdDot-end)*10)
//   — a 0.1-wide soft window along the dick's forward axis.
// - The fragment recomputes the clip factor on the PACKED PRE-displacement
//   local vertex (Unity packs v.vertex into ase_texcoord9) — faithful.
// - ToCatmullRomSpace_float comes from penetration_deform.gdshaderinc (Godot
//   out-params match the HLSL signature). With the feeder uniforms at their
//   zero defaults the include is inert (documented there), so this shader
//   renders the undeformed mesh until the CatmullDeformer runtime feeds it.
// - Color channel roles: RED gates the deformation (this shader), GREEN was the
//   penetrable side (Kobold.shader).
// - Decal UV = texcoord1.xy = UV2 (family); NO fresnel here — the decal lerps
//   by its alpha alone. Smoothness lerps mask.a toward 0.9 by decal.a.
// - HBCS grade identical to kobold_basic/kobold (Rodrigues hue rotation).
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing
//   (see emissive_basic header for the lit-template rationale).
shader_type spatial;

#include "penetration_deform.gdshaderinc"

// Runtime-fed penetrator frame (CatmullDeformer.cs feeds these per-renderer).
uniform vec3 _DickRootWorld = vec3(0.0, 0.0, 0.0);
uniform vec3 _DickForwardWorld = vec3(0.0, 0.0, 0.0);
uniform vec3 _DickRightWorld = vec3(0.0, 0.0, 0.0);
uniform vec3 _DickUpWorld = vec3(0.0, 0.0, 0.0);
uniform float _StartClip = 0.0;
uniform float _EndClip = 0.0;
uniform float _SquashStretchCorrection = 1.0;
uniform float _DistanceToHole = 0.0;
uniform float _DickWorldLength = 1.0;
uniform sampler2D _MainTex : source_color;
uniform sampler2D _DecalColorMap : source_color;   // Unity default "black"
uniform sampler2D _MaskMap;   // linear data: R metallic, A smoothness
uniform sampler2D _BumpMap : hint_normal;
uniform vec4 _HueBrightnessContrastSaturation = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _BumpMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MaskMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_vertex;   // Unity ase_texcoord9 = v.vertex (pre-displacement)

// URP SafeNormalize — zero-length input returns zero.
vec3 safeNormalize(vec3 v) {
	float l = length(v);
	if (l > 0.000001) {
		return v / l;
	}
	return v;
}

// Unity MyCustomExpression1_g726 — the family HBCS grade.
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

void vertex() {
	// Unity VertexFunction(), lines 320-450: dick-space squash-stretch + clip
	// window + Catmull-Rom bend, ABSOLUTE replace.
	vec3 right9_g722 = _DickRightWorld;
	vec3 up9_g722 = _DickUpWorld;
	vec3 forward9_g722 = _DickForwardWorld;
	vec4 appendResult67_g722 = vec4(VERTEX, 1.0);
	vec3 temp_output_68_0_g722 = (MODEL_MATRIX * appendResult67_g722).xyz;
	// ChangeOfBasis9_g722 (rows = right/up/forward) applied via dots.
	vec3 temp_output_12_0_g722 = vec3(dot(right9_g722, temp_output_68_0_g722 - _DickRootWorld),
		dot(up9_g722, temp_output_68_0_g722 - _DickRootWorld),
		dot(forward9_g722, temp_output_68_0_g722 - _DickRootWorld));
	vec3 break15_g722 = temp_output_12_0_g722;
	float temp_output_18_0_g722 = break15_g722.z * _SquashStretchCorrection;
	vec3 appendResult26_g722 = vec3(break15_g722.x, break15_g722.y, temp_output_18_0_g722);
	vec3 appendResult25_g722 = vec3(break15_g722.x / _SquashStretchCorrection,
		break15_g722.y / _SquashStretchCorrection, temp_output_18_0_g722);
	float temp_output_17_0_g722 = _DistanceToHole * 0.5;
	float smoothstepResult23_g722 = smoothstep(0.0, temp_output_17_0_g722, temp_output_18_0_g722);
	float smoothstepResult22_g722 = smoothstep(_DistanceToHole, temp_output_17_0_g722, temp_output_18_0_g722);
	vec3 lerpResult31_g722 = mix(appendResult26_g722, appendResult25_g722,
		min(smoothstepResult23_g722, smoothstepResult22_g722));
	// Length-preservation shift past the hole (verbatim — the SSC cancels).
	vec3 lerpResult32_g722 = mix(lerpResult31_g722,
		temp_output_12_0_g722 + ((_DistanceToHole - (_DickWorldLength * (_DistanceToHole
			/ (_SquashStretchCorrection * _DickWorldLength)))) * vec3(0.0, 0.0, 1.0)),
		step(_DistanceToHole, temp_output_18_0_g722));
	// mul(transpose(basis), v) — the basis transpose columns dotted.
	vec3 temp_output_37_0_g722 = _DickRootWorld + vec3(
		dot(vec3(right9_g722.x, up9_g722.x, forward9_g722.x), lerpResult32_g722),
		dot(vec3(right9_g722.y, up9_g722.y, forward9_g722.y), lerpResult32_g722),
		dot(vec3(right9_g722.z, up9_g722.z, forward9_g722.z), lerpResult32_g722));
	float dotResult42_g722 = dot(_DickForwardWorld, temp_output_68_0_g722 - _DickRootWorld);
	float temp_output_54_0_g722 = 1.0 - (clamp(-( _StartClip - dotResult42_g722) * 10.0, 0.0, 1.0)
		* clamp(-(dotResult42_g722 - _EndClip) * 10.0, 0.0, 1.0));
	vec3 lerpResult106_g722 = mix(_DickRootWorld + (_DickForwardWorld * break15_g722.z),
		temp_output_37_0_g722, temp_output_54_0_g722);
	vec3 worldPosition56_g722 = lerpResult106_g722;
	vec3 worldNormal56_g722 = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Godot's vertex TANGENT is vec3 — the Unity tangent.w handedness is
	// recovered from the engine-computed binormal (BINORMAL = cross(N,T) * w).
	float tangentW = sign(dot(cross(NORMAL, TANGENT), BINORMAL));
	vec3 worldTangentXYZ = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz);
	vec4 worldTangent56_g722 = vec4(worldTangentXYZ, tangentW);
	vec3 worldPositionOUT = vec3(0.0);
	vec3 worldNormalOUT = vec3(0.0);
	vec4 worldTangentOUT = vec4(0.0);
	ToCatmullRomSpace_float(_DickRootWorld, worldPosition56_g722, _DickForwardWorld,
		_DickUpWorld, _DickRightWorld, worldNormal56_g722, worldTangent56_g722,
		worldPositionOUT, worldNormalOUT, worldTangentOUT);
	// Back to object space, gated by vertex color RED; ABSOLUTE replace.
	vec3 lerpResult575 = mix(VERTEX, (inverse(MODEL_MATRIX) * vec4(worldPositionOUT, 1.0)).xyz, COLOR.r);
	world_normal = normalize(mix(NORMAL,
		(inverse(MODEL_MATRIX) * vec4(worldNormalOUT, 0.0)).xyz, COLOR.r));
	VERTEX = lerpResult575;   // ASE_ABSOLUTE_VERTEX_POS: replace
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_vertex = VERTEX;   // o.ase_texcoord9 = v.vertex — post-replacement local pos
}

void fragment() {
	// Unity frag(), lines 613-660 + clip (666-668) + SurfaceData + clearcoat
	// + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);
	vec4 hsbc1_g726 = _HueBrightnessContrastSaturation;
	vec2 uv_MainTex = UV * _MainTex_ST.xy + _MainTex_ST.zw;
	vec4 startColor1_g726 = texture(_MainTex, uv_MainTex);
	vec4 localMyCustomExpression1_g726 = hbcs_grade(hsbc1_g726, startColor1_g726);
	vec2 texCoord103 = UV2 * vec2(1.0, 1.0) + vec2(0.0, 0.0);   // Unity texcoord1.xy
	vec4 tex2DNode104 = texture(_DecalColorMap, texCoord103);   // tex2Dlod lod 0
	vec4 lerpResult105 = mix(localMyCustomExpression1_g726, tex2DNode104, tex2DNode104.a);
	vec2 uv_BumpMap = UV * _BumpMap_ST.xy + _BumpMap_ST.zw;
	vec2 uv_MaskMap = UV * _MaskMap_ST.xy + _MaskMap_ST.zw;
	vec4 tex2DNode102 = texture(_MaskMap, uv_MaskMap);
	float lerpResult108 = mix(tex2DNode102.a, 0.9, tex2DNode104.a);
	// Clip factor recomputed on the packed local vertex (post-replacement local
	// pos — Unity packs v.vertex AFTER replacement too).
	vec3 temp_output_68_0_g722 = (MODEL_MATRIX * vec4(local_vertex, 1.0)).xyz;
	float dotResult42_g722 = dot(_DickForwardWorld, temp_output_68_0_g722 - _DickRootWorld);
	float temp_output_54_0_g722 = 1.0 - (clamp(-( _StartClip - dotResult42_g722) * 10.0, 0.0, 1.0)
		* clamp(-(dotResult42_g722 - _EndClip) * 10.0, 0.0, 1.0));
	float lerpResult583 = mix(1.0, temp_output_54_0_g722, COLOR.r);

	ALBEDO = lerpResult105.rgb;   // float3 Albedo
	NORMAL_MAP = texture(_BumpMap, uv_BumpMap).rgb;   // UnpackNormalScale(tex, 1.0)
	METALLIC = tex2DNode102.r;   // float Metallic
	ROUGHNESS = 1.0 - lerpResult108;   // Smoothness = lerp(mask.a, 0.9, decal.a) -> roughness inverse
	CLEARCOAT = tex2DNode104.a;   // CoatMask = decal alpha
	CLEARCOAT_ROUGHNESS = 1.0 - 0.85;   // CoatSmoothness = 0.85 -> roughness inverse
	// Emission = 0 and Occlusion = 1 (unwritten).
	// Unity clip(Alpha - 0.01) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (lerpResult583 < 0.01) {
		discard;
	}
}