// Port of Unity "WaterStream" (Assets/KoboldKare/Waterfall/WaterStream.shader)
// — the waterfall/stream sibling of WaterSample: dual-speed scrolling normal-map
// layers blended, depth-driven deep/shallow color + whitewash foam (gated by
// mesh vertex color r and a wobble mask), distorted scene-color grab, specular
// workflow (_SPECULAR_SETUP — LIVE here), Emission = albedo. Plus a vertex-stage
// wave wobble displacing vertices along their normals from the same mask map.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// Meta passes are pipeline plumbing Godot handles internally or ignores — and
// Godot's shadow pass runs this vertex displacement too, matching Unity's.
//
// TESSELLATION note: the Unity source carries the ASE tessellation boilerplate
// (16 TESSELLATION_ON references) but nothing ever defines TESSELLATION_ON —
// Unity never compiled that path either, so this is a plain vertex+fragment
// shader. (The port's CPU tessellation route lives in
// KoboldKare/Scripts/Tessellation/MeshTessellator.gd for any mesh that ever
// genuinely needs more density.)
//
// LIVE branches: _SPECULAR_SETUP (Specular output drives Godot's SPECULAR float
// — grayscale scalar, the established lit-template equivalent, not a bit-exact
// F0 mapping), _NORMALMAP + _NORMAL_DROPOFF_TS, _EMISSION, ASE_FOG (Godot
// applies its own environment fog), _RECEIVE_SHADOWS_OFF (no Godot shader-level
// toggle — documented approximation).
// DEAD branches dropped: no _ALPHATEST_ON (Alpha = 1, no clip), transmission/
// translucency/refraction/clearcoat/dbuffer, LOD_FADE_CROSSFADE.
//
// Translation notes:
// - Vertex wobble (live, ADDITIVE — no ASE_ABSOLUTE_VERTEX_POS): Unity samples
//   _WavesMask in the vertex stage (tex2Dlod base level) and offsets along the
//   normal by (mask.r * 1.6 - 0.1) * _WaveWobble (Range 0-2, default 0) — the
//   raw ASE remap (−0.1 + r·(1.5−(−0.1))/(1−0)) simplified with the constant
//   folded; the comment keeps the provenance.
// - Depth is sampled at the DISTORTED screen uv (appendResult200.xy = screenUV +
//   normal*distortion) — unlike WaterSample which sampled the undistorted uv.
//   Eye depth = raw depth through INV_PROJECTION_MATRIX (w-divide, negate z);
//   water eye depth = -VERTEX.z (fragment view space). Both engines' depth is
//   OpenGL-style [0,1] non-reversed.
// - Whitewash system: foamFade * _WhiteWash (slow panner (-0.01,0.01)), plus a
//   vertex-color-gated layer: COLOR.r * whiteWash(panner189).r * wavesMask.r
//   * 1.75 (the ASE 0..1 remap simplified, provenance in comment).
// - Colors: lerp(_DeepColor, _ShalowColor [sic — typo in the Unity property],
//   depthFade), then whitewash toward (1,1,1,0), then the grab toward the
//   distorted scene color by depthFade (opaque water faking refraction;
//   Alpha = 1).
// - hint_screen_texture moves this material into Godot's transparent pipeline
//   (grab ordering); Unity's Transparent queue + ZWrite On -> blend_mix +
//   depth_draw_always + cull_disabled (Cull Off — waterfall cards face both
//   ways). Alpha = 1 so pixels are opaque-replace in practice.
// - Time: _Time.y (t) drives every panner — fed verbatim by the URPGlobals
//   autoload. No flipbook here (no _TimeParameters use).
// - UnpackNormalScale semantics kept (xy *= scale, z lerp by saturate(scale));
//   BlendNormal = normalize((a + b) * 0.5).
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled;

global uniform vec4 _Time;   // (t/20, t, 2t, 3t) — fed by the URPGlobals autoload

uniform sampler2D depth_texture : hint_depth_texture;
uniform sampler2D screen_texture : hint_screen_texture;
uniform sampler2D _WaterNormal : hint_normal;
uniform float _NormalScale = 0.0;
uniform vec4 _DeepColor = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 _ShalowColor = vec4(1.0, 1.0, 1.0, 0.0);   // [sic] Unity property name
uniform float _WaterDepth = 0.0;
uniform float _WaterFalloff = 0.0;
uniform float _WaterSpecular = 0.0;
uniform float _WaterSmoothness = 0.0;
uniform float _Distortion = 0.5;
uniform float _FoamDepth = 0.0;
uniform float _FoamFalloff = 0.0;
uniform float _FoamSpecular = 0.0;
uniform float _FoamSmoothness = 0.0;
uniform float _WaveWobble = 0.0;   // Range(0, 2)
uniform vec4 _WobbleSpeed = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 _WaterSpeed1 = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 _WaterSpeed2 = vec4(0.0, 0.0, 0.0, 0.0);
uniform sampler2D _WavesMask : source_color;
uniform sampler2D _WhiteWash : source_color;
uniform vec4 _WhiteWashSpeed = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 _WaterNormal_ST = vec4(1.0, 1.0, 0.0, 0.0);
// WORLD-UV MODE: when 1.0, mesh UVs are replaced by world XZ / 10 (Unity's
// built-in Plane is 10 units wide, UV 0..1) — for meshes whose exported UVs
// are degenerate (the Waterplane's TEXCOORD_0 has a constant V). Off (0) =
// mesh UVs, exactly like Unity.
uniform float _WorldUVMode = 0.0;

varying vec3 world_pos;
uniform vec4 _WavesMask_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _WhiteWash_ST = vec4(1.0, 1.0, 0.0, 0.0);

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
	// Unity VertexFunction(): wave wobble along the normal from a vertex-stage
	// _WavesMask sample (tex2Dlod base level).
	vec2 uv_WavesMask = UV * _WavesMask_ST.xy + _WavesMask_ST.zw;   // vertex stage: mesh UV (Unity parity; world_pos not yet written)
	vec2 panner182 = _Time.y * _WobbleSpeed.xy + uv_WavesMask;
	vec4 tex2DNode177 = texture(_WavesMask, panner182);
	// raw: (-0.1 + (tex2DNode177.r - 0.0) * (1.5 - -0.1) / (1.0 - 0.0))
	VERTEX += ((tex2DNode177.r * 1.6 - 0.1) * NORMAL * _WaveWobble);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Mesh UV, or world XZ / 10 in world-UV mode (see _WorldUVMode).
	// fract() keeps huge world coordinates from losing float precision
	// (banding artifact at UV >> 10); the noise/panner samples repeat anyway.
	vec2 water_uv = fract(mix(UV, world_pos.xz / 10.0, _WorldUVMode));
	// Unity frag(), lines 554-605: normals, depth colors, whitewash, grab, PBR outs.
	vec2 uv_WaterNormal = water_uv * _WaterNormal_ST.xy + _WaterNormal_ST.zw;
	vec2 panner22 = _Time.y * _WaterSpeed1.xy + uv_WaterNormal;
	vec3 unpack23 = aseUnpackNormal(texture(_WaterNormal, panner22).rgb, _NormalScale);
	vec2 panner19 = _Time.y * _WaterSpeed2.xy + uv_WaterNormal;
	vec3 unpack17 = aseUnpackNormal(texture(_WaterNormal, panner19).rgb, _NormalScale);
	vec3 temp_output_24_0 = aseBlendNormal(unpack23, unpack17);
	vec3 temp_output_98_0 = temp_output_24_0 * _Distortion;

	// Scene depth sampled at the DISTORTED screen uv (appendResult200.xy).
	vec2 distortedUV = SCREEN_UV + temp_output_98_0.xy;
	float rawDepth = texture(depth_texture, distortedUV).r;
	vec3 ndc = vec3(distortedUV * 2.0 - 1.0, rawDepth);
	vec4 viewPos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	viewPos /= viewPos.w;
	float eyeDepth1 = -viewPos.z;          // Unity LinearEyeDepth(scene)
	float waterEyeDepth = -VERTEX.z;       // Unity ScreenPos.w
	float temp_output_3_0 = eyeDepth1 - waterEyeDepth;

	float temp_output_94_0 = clamp(pow(abs(temp_output_3_0 + _WaterDepth), _WaterFalloff), 0.0, 1.0);
	vec4 lerpResult13 = mix(_DeepColor, _ShalowColor, temp_output_94_0);
	vec4 color0 = vec4(1.0, 1.0, 1.0, 0.0);   // Unity _Color0 constant

	vec2 uv_WhiteWash = water_uv * _WhiteWash_ST.xy + _WhiteWash_ST.zw;
	vec2 panner116 = _Time.y * vec2(-0.01, 0.01) + uv_WhiteWash;
	float temp_output_114_0 = clamp(pow(abs(temp_output_3_0 + _FoamDepth), _FoamFalloff), 0.0, 1.0)
		* texture(_WhiteWash, panner116).r;
	vec4 lerpResult117 = mix(lerpResult13, color0, temp_output_114_0);

	vec2 panner189 = _Time.y * _WhiteWashSpeed.xy + uv_WhiteWash;
	vec2 uv_WavesMask = water_uv * _WavesMask_ST.xy + _WavesMask_ST.zw;
	vec2 panner182 = _Time.y * _WobbleSpeed.xy + uv_WavesMask;
	vec4 tex2DNode177 = texture(_WavesMask, panner182);
	// raw remap: (0.0 + (tex2DNode177.r - 0.0) * (1.75 - 0.0) / (1.0 - 0.0))
	vec4 lerpResult192 = mix(lerpResult117, color0, clamp(
		COLOR.r * texture(_WhiteWash, panner189).r * (tex2DNode177.r * 1.75), 0.0, 1.0));

	vec4 fetchOpaqueVal65 = vec4(texture(screen_texture, SCREEN_UV + temp_output_98_0.xy).rgb, 1.0);
	vec4 lerpResult93 = mix(lerpResult192, fetchOpaqueVal65, temp_output_94_0);

	float lerpResult130 = mix(_WaterSpecular, _FoamSpecular, temp_output_114_0);
	float lerpResult133 = mix(_WaterSmoothness, _FoamSmoothness, temp_output_114_0);

	ALBEDO = lerpResult93.rgb;   // float3 Albedo
	NORMAL_MAP = temp_output_24_0 * 0.5 + 0.5;   // tangent-space Normal -> engine TBN
	EMISSION = lerpResult93.rgb;   // float3 Emission — same composite as albedo
	SPECULAR = lerpResult130;   // _SPECULAR_SETUP workflow (live here)
	METALLIC = 0.0;   // float Metallic = 0
	ROUGHNESS = 1.0 - lerpResult133;   // Smoothness -> roughness inverse
	// Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
	ALPHA = 1.0;
}