// Port of Unity "Naelstrof/Bouncy" (Assets/KoboldKare/Shaders/Bouncy.shader) —
// opaque PBR surface (metallic workflow via _MaskMap) with a sine "bounce"
// vertex displacement along configurable axes.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly/DepthNormals/Meta passes are
// pipeline plumbing Godot handles internally or ignores — Godot's shadow pass
// uses the displaced vertex too, matching Unity's ShadowCaster.
//
// Translation notes:
// - VERTEX DISPLACEMENT (live, ADDITIVE — ASE_ABSOLUTE_VERTEX_POS is NOT defined,
//   so v.vertex.xyz += value):
//     t = _TimeParameters.x * 3.0  (x = RAW seconds, UnityInput.hlsl:44, fed by
//       the URPGlobals autoload)
//     squash = (dot(_BounceAxis, vertex) + _BounceOffset) * 0.5
//     value  = (_BounceAxis * abs(sin(t)) + _BounceSideAxis * sin(t)) * squash
//              * _BounceAmount
//   _BounceAxis / _BounceSideAxis are declared float3 in the Unity HLSL
//   (Bouncy.shader lines 263-264) despite the float4 Properties defaults —
//   ported as vec3.
// - _NORMAL_DROPOFF_TS + _NORMALMAP: tangent-space normal map at scale 1.0 ->
//   Godot's NORMAL_MAP (the engine does the unpack; Unity's UnpackNormalScale
//   scale is 1.0 so nothing is lost). Requires mesh tangents (Godot generates
//   them on import when missing).
// - Metallic workflow: Metallic = _MaskMap.r, Occlusion = _MaskMap.g,
//   Smoothness = _MaskMap.a -> ROUGHNESS = 1 - a. No _SPECULAR_SETUP define ->
//   SPECULAR stays at its 0.5 default. Emission = 0 (no _EMISSION) -> unwritten.
// - Alpha = 1 and _ALPHATEST_ON is NOT defined -> no cutout, no ALPHA write.
//   Blend One Zero + ZWrite On + Cull Back + Queue Geometry are Godot defaults.
// - Engine-managed approximations: bakedGI / SH sampling / vertexLighting / fog /
//   shadow plumbing (see emissive_basic header for the full lit-template
//   rationale). ASE_FOG is defined; Godot applies its own environment fog.
// - Dead Unity branches dropped: _TRANSMISSION_ASE/_TRANSLUCENCY_ASE/_REFRACTION_ASE/
//   _CLEARCOAT/_DBUFFER/TESSELLATION_ON/DEBUG_DISPLAY are not defined.
shader_type spatial;

global uniform vec4 _TimeParameters;   // fed by the URPGlobals autoload

uniform vec3 _BounceAxis = vec3(0.0, 0.0, 1.0);
uniform vec3 _BounceSideAxis = vec3(0.0, 1.0, 0.0);
uniform sampler2D _BaseColorMap : source_color;
uniform sampler2D _NormalMap : hint_normal;
uniform sampler2D _MaskMap;   // linear data map: R metallic, G occlusion, A smoothness
uniform float _BounceOffset = 0.25;   // Range(-1, 1)
uniform float _BounceAmount = 0.0;    // Range(0, 1)
uniform vec4 _BaseColorMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _NormalMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MaskMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

void vertex() {
	// Unity VertexFunction(), lines 299-314: sine bounce along the two axes.
	float mulTime34 = _TimeParameters.x * 3.0;
	float dotResult14 = dot(_BounceAxis, VERTEX);
	float temp_output_33_0 = (dotResult14 + _BounceOffset) * 0.5;
	VERTEX += ((_BounceAxis * abs(sin(mulTime34)) * temp_output_33_0)
		+ (_BounceSideAxis * sin(mulTime34) * temp_output_33_0)) * _BounceAmount;
}

void fragment() {
	// Unity frag(), lines 505-519 + SurfaceData assembly + UniversalFragmentPBR.
	vec2 uv_BaseColorMap = UV * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
	vec2 uv_NormalMap = UV * _NormalMap_ST.xy + _NormalMap_ST.zw;
	vec2 uv_MaskMap = UV * _MaskMap_ST.xy + _MaskMap_ST.zw;
	vec4 tex2DNode22 = texture(_MaskMap, uv_MaskMap);

	ALBEDO = texture(_BaseColorMap, uv_BaseColorMap).rgb;   // float3 Albedo
	NORMAL_MAP = texture(_NormalMap, uv_NormalMap).rgb;   // UnpackNormalScale(tex, 1.0)
	METALLIC = tex2DNode22.r;   // float Metallic
	ROUGHNESS = 1.0 - tex2DNode22.a;   // Smoothness = tex2DNode22.a -> roughness inverse
	AO = tex2DNode22.g;   // float Occlusion — Godot's occlusion output is named AO
}