// Port of Unity "ASESampleShaders/Water/WaterSample"
// (KoboldKare/Assets/KoboldKare/Shaders/WaterSample.shader) — opaque water surface
// that fakes refraction: depth-driven shallow/deep color blend, shoreline foam,
// speed-vector 8x8 flipbook normal animation, distorted scene-color grab, HDR
// color emission, specular workflow (Alpha = 1, no clip).
//
// Scope: Forward pass only (LightMode UniversalForward). DepthOnly/DepthNormals/
// Meta passes are pipeline plumbing Godot handles internally or ignores.
//
// LIVE branches (Forward pass defines): _SPECULAR_SETUP (specular workflow ->
// SPECULAR), _NORMALMAP + _NORMAL_DROPOFF_TS (tangent-space bump), ASE_FOG (Godot
// applies its own environment fog to lit materials), _EMISSION.
// DEAD branches dropped (not defined): _TRANSMISSION_ASE, _TRANSLUCENCY_ASE,
// _REFRACTION_ASE, _CLEARCOAT, _ALPHATEST_ON, ASE_FINAL_COLOR_ALPHA_MULTIPLY,
// ASE_DEPTH_WRITE_ON.
//
// Translation notes:
// - Scene depth (Unity LinearEyeDepth(SHADERGRAPH_SAMPLE_SCENE_DEPTH(screenUV))
//   minus ScreenPos.w): Godot equivalent = raw depth at SCREEN_UV through
//   INV_PROJECTION_MATRIX, minus the water fragment's own view-space depth.
//   Both engines use OpenGL-style [0,1] depth. This drives the shallow/deep
//   blend (temp_output_94_0) and shoreline foam (temp_output_114_0).
// - Scene-color grab (fetchOpaqueVal65 = SHADERGRAPH_SAMPLE_SCENE_COLOR at the
//   grab pos offset by Normal.xy * _Distortion): Godot hint_screen_texture —
//   the water surface is opaque (Alpha = 1) and composites the distorted
//   background INTO its albedo, exactly like the Unity grab. Sampling
//   hint_screen_texture moves this material into Godot's transparent pipeline
//   (grab-pass ordering); Unity requested ZWrite On — Godot's transparent
//   pipeline skips depth writes, a documented deviation.
// - Time: _Time and _TimeParameters are URP's globals (UnityInput.hlsl:40,44 —
//   _Time = (t/20, t, 2t, 3t); _TimeParameters.x = RAW seconds), fed verbatim by
//   the URPGlobals autoload.
// - Normal path (_NORMAL_DROPOFF_TS): the blended flipbook normal is
//   tangent-space; Godot's NORMAL_MAP builtin gets it encoded 0..1 and the
//   engine applies the TBN transform (mesh tangents; generated on import when
//   missing). UnpackNormalScale semantics kept: xy *= scale, z lerp'd toward 1
//   by saturate(scale) — the engine reconstructs z from xy afterwards.
// - BlendNormal(unpack23, unpack17) = normalize((a + b) * 0.5) (ASE helper).
// - HLSL fmod is trunc-based; the floor-based helper + ASE's own
//   `+= (x < 0) ? total : 0` guard agree on every path this shader takes.
// - Unity grabScreenPos == SCREEN_UV (normalized screen coords in URP).
// - Dead Unity plumbing dropped: tessellation (never compiled), vertex stage is
//   passthrough, BakedGI/SH/vertexLighting/shadowCoord are engine-managed in Godot.
shader_type spatial;
render_mode cull_back;   // Unity Cull Back; opaque replace blending + ZWrite On are Godot defaults (Unity SrcAlpha*1 + OneMinusSrcAlpha*0 == replace at Alpha = 1)

global uniform vec4 _Time;            // (t/20, t, 2t, 3t) — fed by the URPGlobals autoload
global uniform vec4 _TimeParameters;  // (t, sin(t), cos(t)) — fed by the URPGlobals autoload

uniform sampler2D _WaterNormal : hint_normal;
uniform float _NormalScale = 0.0;
uniform vec4 _Color = vec4(0.0, 0.0, 0.0, 0.0);   // [HDR]
uniform float _WaterDepth = 0.0;
uniform float _WaterFalloff = 0.0;
uniform float _WaterSpecular = 0.0;
uniform float _WaterSmoothness = 0.0;
uniform float _Distortion = 0.5;
uniform sampler2D _Foam : source_color;
uniform float _FoamDepth = 0.0;
uniform float _FoamFalloff = 0.0;
uniform float _FoamSpecular = 0.0;
uniform float _FoamSmoothness = 0.0;
uniform vec4 _WaterSpeed = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 _FoamSpeed = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 _WaterSpeedAlso = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 _WaterNormal_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _Foam_ST = vec4(1.0, 1.0, 0.0, 0.0);

uniform sampler2D depth_texture : hint_depth_texture;
uniform sampler2D screen_texture : hint_screen_texture;

// HLSL fmod is trunc-based; Godot needs the floor variant (see header note).
float aseFmod(float a, float b) {
	return a - b * floor(a / b);
}

// ASE BlendNormal.
vec3 aseBlendNormal(vec3 a, vec3 b) {
	return normalize((a + b) * 0.5);
}

// UnpackNormalScale(packed, _NormalScale) per URP Packing.hlsl: xy *= scale,
// z lerps toward 1 by saturate(scale).
vec3 aseUnpackNormal(vec3 packed, float scale) {
	vec3 n = packed * 2.0 - 1.0;
	n.xy *= scale;
	n.z = mix(1.0, n.z, clamp(scale, 0.0, 1.0));
	return n;
}

void fragment() {
	// Unity frag(), lines 517-622: scene depth, shallow/deep blend, foam,
	// two 8x8 flipbook normal layers, scene grab, surface outputs.
	float rawDepth = texture(depth_texture, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, rawDepth);
	vec4 viewPos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	viewPos /= viewPos.w;
	float eyeDepth1 = -viewPos.z;            // Unity LinearEyeDepth(scene)
	float waterEyeDepth = -VERTEX.z;         // Unity ScreenPos.w (view-space eye depth)
	float temp_output_89_0 = abs((eyeDepth1 - waterEyeDepth));

	float temp_output_94_0 = clamp(pow(abs((temp_output_89_0 + _WaterDepth)), _WaterFalloff), 0.0, 1.0);
	vec4 lerpResult13 = mix(
		clamp((_Color - vec4(0.9, 0.75, 0.75, 0.0)), vec4(0.0), vec4(1.0)),
		clamp(_Color, vec4(0.0), vec4(1.0)), temp_output_94_0);
	vec2 uv_Foam = UV * _Foam_ST.xy + _Foam_ST.zw;
	vec2 panner116 = _Time.y * (_FoamSpeed.xy * vec2(0.1, 0.1)) + uv_Foam;
	float temp_output_114_0 = clamp(pow(abs((temp_output_89_0 + _FoamDepth)), _FoamFalloff), 0.0, 1.0)
		* texture(_Foam, panner116).r;
	vec4 lerpResult117 = mix(lerpResult13,
		clamp((_Color + vec4(0.08664116, 0.5566038, 0.5300022, 0.0)), vec4(0.0), vec4(1.0)),
		temp_output_114_0);

	vec2 uv_WaterNormal = UV * _WaterNormal_ST.xy + _WaterNormal_ST.zw;
	vec2 panner22 = _Time.y * (_WaterSpeed.xy * vec2(0.1, 0.1)) + uv_WaterNormal;
	// Flipbook 8x8 (Unity node 184):
	float fbtotaltiles184 = 8.0 * 8.0;
	float fbcolsoffset184 = 1.0 / 8.0;
	float fbrowsoffset184 = 1.0 / 8.0;
	float fbspeed184 = _TimeParameters.x * 24.0;
	vec2 fbtiling184 = vec2(fbcolsoffset184, fbrowsoffset184);
	float fbcurrenttileindex184 = round(aseFmod(fbspeed184 + 0.0, fbtotaltiles184));
	fbcurrenttileindex184 += (fbcurrenttileindex184 < 0.0) ? fbtotaltiles184 : 0.0;
	float fblinearindextox184 = round(aseFmod(fbcurrenttileindex184, 8.0));
	float fboffsetx184 = fblinearindextox184 * fbcolsoffset184;
	float fblinearindextoy184 = round(aseFmod((fbcurrenttileindex184 - fblinearindextox184) / 8.0, 8.0));
	fblinearindextoy184 = (8.0 - 1.0) - fblinearindextoy184;   // tiles top-to-bottom
	float fboffsety184 = fblinearindextoy184 * fbrowsoffset184;
	vec2 fbuv184 = fract(panner22) * fbtiling184 + vec2(fboffsetx184, fboffsety184);
	vec3 unpack23 = aseUnpackNormal(texture(_WaterNormal, fbuv184).rgb, _NormalScale);

	vec2 panner19 = _Time.y * (_WaterSpeedAlso.xy * vec2(0.1, 0.1)) + uv_WaterNormal;
	// Flipbook 8x8 (Unity node 187) — identical math, second layer:
	float fbtotaltiles187 = 8.0 * 8.0;
	float fbcolsoffset187 = 1.0 / 8.0;
	float fbrowsoffset187 = 1.0 / 8.0;
	float fbspeed187 = _TimeParameters.x * 24.0;
	vec2 fbtiling187 = vec2(fbcolsoffset187, fbrowsoffset187);
	float fbcurrenttileindex187 = round(aseFmod(fbspeed187 + 0.0, fbtotaltiles187));
	fbcurrenttileindex187 += (fbcurrenttileindex187 < 0.0) ? fbtotaltiles187 : 0.0;
	float fblinearindextox187 = round(aseFmod(fbcurrenttileindex187, 8.0));
	float fboffsetx187 = fblinearindextox187 * fbcolsoffset187;
	float fblinearindextoy187 = round(aseFmod((fbcurrenttileindex187 - fblinearindextox187) / 8.0, 8.0));
	fblinearindextoy187 = (8.0 - 1.0) - fblinearindextoy187;
	float fboffsety187 = fblinearindextoy187 * fbrowsoffset187;
	vec2 fbuv187 = fract(panner19) * fbtiling187 + vec2(fboffsetx187, fboffsety187);
	vec3 unpack17 = aseUnpackNormal(texture(_WaterNormal, fbuv187).rgb, _NormalScale);

	vec3 temp_output_24_0 = aseBlendNormal(unpack23, unpack17);

	// Distorted scene grab: the opaque water composites the refracted
	// background into its albedo (Unity fetchOpaqueVal65 + lerpResult93).
	vec4 fetchOpaqueVal65 = vec4(texture(screen_texture, SCREEN_UV + temp_output_24_0.xy * _Distortion).rgb, 1.0);
	vec4 lerpResult93 = mix(lerpResult117, fetchOpaqueVal65, temp_output_94_0);

	float lerpResult130 = mix(_WaterSpecular, _FoamSpecular, temp_output_114_0);
	float lerpResult133 = mix(_WaterSmoothness, _FoamSmoothness, temp_output_114_0);

	ALBEDO = lerpResult93.rgb;   // float3 Albedo
	NORMAL_MAP = temp_output_24_0 * 0.5 + 0.5;   // tangent-space Normal -> engine TBN
	EMISSION = clamp((_Color - vec4(1.0, 1.0, 1.0, 0.0)), vec4(0.0), vec4(1.0)).rgb;   // [HDR] glow above white
	SPECULAR = lerpResult130;   // _SPECULAR_SETUP workflow
	METALLIC = 0.0;   // float Metallic = 0
	ROUGHNESS = 1.0 - lerpResult133;   // Smoothness -> roughness inverse
	// Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
	ALPHA = 1.0;
}