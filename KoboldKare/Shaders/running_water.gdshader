// Port of Unity "RunningWater" (Assets/KoboldKare/Shaders/RunningWater.shader)
// — flowing water surface: an 8x8 flipbook bump-map animation panned by
// _WaterSpeed, shaded by an exponential DEPTH FOG whose scalar is both the
// albedo and the emission (water fogs toward white as the scene behind it
// recedes), on a metallic-workflow PBR surface. Alpha = 1.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// Meta passes are pipeline plumbing Godot handles internally or ignores.
//
// LIVE branches: _NORMALMAP + _NORMAL_DROPOFF_TS (tangent bump), _EMISSION,
// ASE_FOG (Godot applies its own environment fog on top of the graph's depth
// fog), _RECEIVE_SHADOWS_OFF (Unity skips shadow attuation for this material —
// Godot has no shader-level receive-shadow toggle, a documented approximation).
// DEAD branches dropped: no _ALPHATEST_ON/_SPECULAR_SETUP (metallic workflow,
// Specular output dead)/_TRANSMISSION_ASE/_TRANSLUCENCY_ASE/_REFRACTION_ASE/
// _CLEARCOAT/_DBUFFER; tessellation never compiled; vertex is passthrough.
//
// Translation notes:
// - DEPTH FOG (the core look): Unity reconstructs the scene point behind each
//   pixel (scene depth -> NDC -> unity_CameraInvProjection -> camera-to-world)
//   and compares distance(camera, scenePoint) vs distance(camera, waterPoint):
//     amount = exp2( pow( abs( _FogIntensity * -(sceneDist - waterDist) ), 2.0 ) )
//   Albedo = Emission = amount.xxx (grayscale). Ported with Godot's
//   hint_depth_texture + INV_PROJECTION_MATRIX (+ INV_VIEW_MATRIX for the world
//   point). UnStereo is identity (no stereo) and InvertDepthDirURP is identity
//   without UNITY_REVERSED_Z — Godot depth is non-reversed [0,1] like the
//   non-reversed Unity path, so both helpers collapse away.
// - FLIPBOOK: same 8x8 grid as WaterSample, but speed = _TimeParameters.x *
//   _FrameRate (RAW seconds — UnityInput.hlsl:44; fed verbatim by the URPGlobals
//   autoload). Panner uses _Time.y (t). half2 fbuv = fract(panner) * tiling +
//   offset; the float2 assignment truncates Unity's float4 panner to xy.
// - DOUBLE UNPACK quirk kept verbatim: UnpackNormalScale(UnpackNormalScale(tex,
//   1.0), _NormalScale) — the outer unpack scales xy by _NormalScale and lerps z
//   toward 1 by saturate(_NormalScale), and Unity ALSO repeats the z-lerp on the
//   line after. NORMAL_MAP = result * 0.5 + 0.5 (engine applies TBN; mesh
//   tangents, generated on import when missing).
// - State: Unity queue Transparent + Blend SrcAlpha OneMinusSrcAlpha + ZWrite On
//   -> blend_mix + depth_draw_always (Godot transparent passes skip depth writes
//   by default; this forces the Unity behavior). Alpha = 1 so pixels are
//   opaque-replace in practice.
// - Smoothness = _Smoothness -> ROUGHNESS = 1 - _Smoothness; Occlusion = 1
//   (unwritten); no _SPECULAR_SETUP so SPECULAR stays at its 0.5 default.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;

global uniform vec4 _Time;            // (t/20, t, 2t, 3t) — fed by the URPGlobals autoload
global uniform vec4 _TimeParameters;  // (t, sin(t), cos(t)) — fed by the URPGlobals autoload

uniform sampler2D depth_texture : hint_depth_texture;
uniform sampler2D _BumpMap : hint_normal;
uniform vec4 _WaterSpeed = vec4(0.0, 0.0, 0.0, 0.0);
uniform float _Smoothness = 1.0;     // Range(0, 1)
uniform float _Metallic = 0.0;       // Range(0, 1)
uniform float _NormalScale = 1.0;    // Range(0, 10)
uniform float _FrameRate = 32.0;     // Range(0, 60)
uniform float _FogIntensity = 0.0;   // Range(0, 100)
uniform vec4 _BumpMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

varying vec3 world_pos;

// HLSL fmod is trunc-based; the floor variant + ASE's own negative guard agree
// on every path this shader takes.
float aseFmod(float a, float b) {
	return a - b * floor(a / b);
}

// UnpackNormalScale(packed, scale) per URP Packing.hlsl: xy *= scale,
// z lerps toward 1 by saturate(scale).
vec3 aseUnpackNormal(vec3 packed, float scale) {
	vec3 n = packed * 2.0 - 1.0;
	n.xy *= scale;
	n.z = mix(1.0, n.z, clamp(scale, 0.0, 1.0));
	return n;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;   // passthrough + world pos
}

void fragment() {
	// Unity frag(), lines 523-582: depth-fog scalar, flipbook bump, surface.
	float rawDepth = texture(depth_texture, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, rawDepth);
	vec4 viewPos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	viewPos /= viewPos.w;
	vec3 worldScenePos = (INV_VIEW_MATRIX * vec4(viewPos.xyz, 1.0)).xyz;
	float sceneDist = distance(CAMERA_POSITION_WORLD, worldScenePos);
	float waterDist = distance(CAMERA_POSITION_WORLD, world_pos);
	float saferPower180 = abs(_FogIntensity * -(sceneDist - waterDist));
	float temp_output_178_0 = exp2(pow(saferPower180, 2.0));

	vec2 uv_BumpMap = UV * _BumpMap_ST.xy + _BumpMap_ST.zw;
	vec2 panner13 = _Time.y * _WaterSpeed.xy + uv_BumpMap;
	// Flipbook 8x8 (Unity node 31):
	float fbtotaltiles31 = 8.0 * 8.0;
	float fbcolsoffset31 = 1.0 / 8.0;
	float fbrowsoffset31 = 1.0 / 8.0;
	float fbspeed31 = _TimeParameters.x * _FrameRate;
	vec2 fbtiling31 = vec2(fbcolsoffset31, fbrowsoffset31);
	float fbcurrenttileindex31 = round(aseFmod(fbspeed31 + 0.0, fbtotaltiles31));
	fbcurrenttileindex31 += (fbcurrenttileindex31 < 0.0) ? fbtotaltiles31 : 0.0;
	float fblinearindextox31 = round(aseFmod(fbcurrenttileindex31, 8.0));
	float fboffsetx31 = fblinearindextox31 * fbcolsoffset31;
	float fblinearindextoy31 = round(aseFmod((fbcurrenttileindex31 - fblinearindextox31) / 8.0, 8.0));
	fblinearindextoy31 = (8.0 - 1.0) - fblinearindextoy31;   // tiles top-to-bottom
	float fboffsety31 = fblinearindextoy31 * fbrowsoffset31;
	vec2 fbuv31 = fract(panner13) * fbtiling31 + vec2(fboffsetx31, fboffsety31);
	// Double unpack quirk: UnpackNormalScale(UnpackNormalScale(tex, 1.0), _NormalScale),
	// plus Unity's extra z-lerp line after.
	vec3 unpack29 = aseUnpackNormal(texture(_BumpMap, fbuv31).rgb, _NormalScale);
	unpack29.z = mix(1.0, unpack29.z, clamp(_NormalScale, 0.0, 1.0));

	ALBEDO = vec3(temp_output_178_0);   // float3 Albedo = depth-fog scalar (grayscale)
	NORMAL_MAP = unpack29 * 0.5 + 0.5;   // tangent-space Normal -> engine TBN
	EMISSION = vec3(temp_output_178_0);   // float3 Emission = same scalar
	METALLIC = _Metallic;   // float Metallic
	ROUGHNESS = 1.0 - _Smoothness;   // Smoothness -> roughness inverse
	// Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
	ALPHA = 1.0;
}