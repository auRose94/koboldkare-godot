// Port of Unity "Leafs URP" (Assets/KoboldKare/Shaders/Leafs URP.shader) — the
// tree LEAF material: wind sway with FOUR selectable wind modes (Leaves / Palm
// / Grass / Off via _WindModeLeaves), per-leaf flutter driven by vertex color
// G/B, HSV color variation per instance (vertex color G shifts hue), alpha
// cutout, and skin-style TRANSLUCENCY folded into Godot's BACKLIGHT.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly passes run the same vertex
// chain in Unity — Godot's shadow pass runs this vertex() too (the cutout
// applies there as well, matching).
//
// LIVE branches: _ALPHATEST_ON (clip(Alpha - _Cutoff) -> explicit discard,
// opaque-safe), _TRANSLUCENCY_ASE (Translucency = AO -> BACKLIGHT fold, the
// kobold.gdshader approximation; the view-dependent scattering term is not
// expressible without overriding Godot's light()), _NORMALMAP +
// _NORMAL_DROPOFF_TS, ASE_FOG (Godot env fog), ASE_ABSOLUTE_VERTEX_POS
// (vertex REPLACED).
// DEAD branches dropped: _EMISSION (0), _SPECULAR_SETUP (metallic workflow),
// clearcoat (_CLEARCOAT defined but CoatMask = 0), _DBUFFER,
// LOD_FADE_CROSSFADE, tessellation boilerplate.
//
// Translation notes:
// - WIND MODES (g499 helper chain, verbatim): the Bark wind rotation first,
//   then a per-leaf flutter term sinFunc = sin(randomTime*200*(0.2 +
//   COLOR.g) + COLOR.g*10 + turbulence + worldV.z/2) scaled by
//   COLOR.b * (angle + WindStrength/200) * (_WindTurbulence *
//   _GlobalTurbulenceInfluence). If252_g499 selects per _WindModeLeaves:
//   0 Leaves (flutter on +Y), 1 Palm (flutter along the world normal, which
//   DIVIDES BY COLOR.R — Unity hazard kept, dormant in Leaves mode), 2 Grass
//   (flutter on +X/+Z weighted by the wind-direction axes), 3 Off.
// - Wind globals _WindStrength/_RandomWindOffset/_WindPulse/_WindDirection
//   (shared with bark_urp) plus _WindTurbulence/_GlobalTurbulenceInfluence/
//   _WindModeLeaves are Unity GLOBAL floats fed by the game's wind system;
//   ported as Godot global uniforms registered by URPGlobals with default 0
//   (inert until fed — Leaves-mode flutter is 0 without turbulence).
// - DirectionalEquation quirk: HLSL `1 / 2` is integer division = 0 — kept.
// - HSV variation (g498): RGBToHSV(albedo) -> hue += ((COLOR.g - 0.5) *
//   _ColorVariation + _Hue), sat *= _Saturation, value *= _Value ->
//   HSVToRGB -> lerp back toward the un-shifted color by _ColorShifting
//   (int enum On=0/Off=1 — default 1 means the shift is OFF unless enabled).
//   The ASE RGBToHSV/HSVToRGB helpers are transcribed verbatim.
// - Fragment: Alpha = albedo tex .a; clip(Alpha - _Cutoff) -> explicit
//   discard (opaque pipeline; Cull Off -> cull_disabled for two-sided
//   leaves). Smoothness from albedo.r x _Glossiness; AO from
//   lerp(1, COLOR.a, _OcclusionStrength) -> Godot AO.
// - Palm mode divides by COLOR.r (Unity hazard, dormant in Leaves mode).
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing
//   (see emissive_basic header for the lit-template rationale).
shader_type spatial;
render_mode cull_disabled;

global uniform vec4 _TimeParameters;   // fed by the URPGlobals autoload
global uniform float _WindStrength = 0.0;
global uniform float _RandomWindOffset = 0.0;
global uniform float _WindPulse = 0.0;
global uniform float _WindDirection = 0.0;
global uniform float _WindTurbulence = 0.0;

uniform vec4 _Color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D _MainTex : source_color;
uniform float _Cutoff = 0.5;    // Range(0, 1)
uniform sampler2D _BumpMap : hint_normal;
uniform float _BumpScale = 1.0;
uniform float _Hue = -0.5;            // Range(-0.5, 0.5)
uniform float _Value = 1.0;           // Range(0, 3)
uniform float _Saturation = 1.0;      // Range(0, 2)
uniform float _ColorVariation = 0.15; // Range(0, 0.3)
uniform float _OcclusionStrength = 0.6;   // Range(0, 1)
uniform float _Metallic = 0.0;            // Range(0, 1)
uniform float _Glossiness = 0.0;          // Range(0, 1)
uniform float _ColorShifting = 1.0;       // Enum(On=0, Off=1) — 1 = original albedo (shift off)
uniform float _GlobalWindInfluence = 1.0;          // Range(0, 1)
uniform float _GlobalTurbulenceInfluence = 1.0;    // Range(0, 1)
uniform float _WindModeLeaves = 0.0;   // Enum(Leaves=0, Palm=1, Grass=2, Off=3) — material property in Unity
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _BumpMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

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

// UnpackNormalScale(packed, scale) per URP Packing.hlsl.
vec3 aseUnpackNormal(vec3 packed, float scale) {
	vec3 n = packed * 2.0 - 1.0;
	n.xy *= scale;
	n.z = mix(1.0, n.z, clamp(scale, 0.0, 1.0));
	return n;
}

// ASE RGBToHSV (source, verbatim).
vec3 rgbToHSV(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

// ASE HSVToRGB (source, verbatim).
vec3 hsvToRGB(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void vertex() {
	// Unity VertexFunction() g499 helper chain: wind rotation + mode switch.
	float t = _TimeParameters.x;
	float mSwitch = _WindModeLeaves;
	vec3 worldV = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;   // w=0: rotation-only
	float VAR_WindStrength43_g499 = _WindStrength * _GlobalWindInfluence;
	vec2 objectXZ = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	float dotResult2_g500 = dot(objectXZ, vec2(12.9898, 78.233));
	float lerpResult8_g500 = mix(0.8, (_RandomWindOffset / 2.0 + 0.9), fract(sin(dotResult2_g500) * 43758.55));
	float VAR_RandomTime16_g499 = (t * 0.05) * lerpResult8_g500;
	float FUNC_Turbulence36_g499 = sin(VAR_RandomTime16_g499 * 40.0 - worldV.z / 15.0) * 0.5;
	float FUNC_Angle73_g499 = VAR_WindStrength43_g499
		* (1.0 + sin(VAR_RandomTime16_g499 * 2.0 + FUNC_Turbulence36_g499
			- worldV.z / 50.0 - COLOR.r / 20.0))
		* sqrt(COLOR.r) * 0.2 * _WindPulse;
	float VAR_SinA80_g499 = sin(FUNC_Angle73_g499);
	float VAR_CosA78_g499 = cos(FUNC_Angle73_g499);
	// DirectionalEquation returns float2(zL, xL); Unity's x-lerp weight is
	// break165.x (= zL) and the z weight is break165.y (= xL) — verbatim.
	float d = _WindDirection * 0.0174532924;
	vec2 break165_g499 = vec2(sin(d), cos(d));
	float VAR_xLerp83_g499 = break165_g499.x;
	float VAR_zLerp95_g499 = break165_g499.y;
	float lerpResult118_g499 = mix(worldV.x, (worldV.y * VAR_SinA80_g499 + worldV.x * VAR_CosA78_g499), VAR_xLerp83_g499);
	float lerpResult120_g499 = mix(worldV.z, (worldV.y * VAR_SinA80_g499 + worldV.z * VAR_CosA78_g499), VAR_zLerp95_g499);
	vec3 FUNC_vertexPos123_g499 = vec3(lerpResult118_g499,
		(worldV.y * VAR_CosA78_g499 - worldV.z * VAR_SinA80_g499),
		lerpResult120_g499);
	// Per-leaf flutter (shared by Leaves/Palm/Grass modes).
	float FUNC_SinFunction195_g499 = sin(VAR_RandomTime16_g499 * 200.0 * (0.2 + COLOR.g)
		+ COLOR.g * 10.0 + FUNC_Turbulence36_g499 + worldV.z / 2.0);
	float VAR_GlobalWindTurbulence194_g499 = _WindTurbulence * _GlobalTurbulenceInfluence;
	float flutter = FUNC_SinFunction195_g499 * COLOR.b * (FUNC_Angle73_g499 + (VAR_WindStrength43_g499 / 200.0)) * VAR_GlobalWindTurbulence194_g499;
	// Mode 0 Leaves: flutter on +Y.
	vec3 m_Leaves252_g499 = vec3(FUNC_vertexPos123_g499.x, FUNC_vertexPos123_g499.y + flutter, FUNC_vertexPos123_g499.z);
	// Mode 1 Palm: flutter along the world normal (divides by COLOR.r — Unity hazard).
	vec3 normalizedWorldNormal = normalize((MODEL_NORMAL_MATRIX * NORMAL));
	vec3 appendResult234_g499 = vec3(normalizedWorldNormal.x * COLOR.g,
		normalizedWorldNormal.y / max(COLOR.r, 0.000001),
		normalizedWorldNormal.z * COLOR.g);
	vec3 m_Palm252_g499 = flutter * appendResult234_g499 + FUNC_vertexPos123_g499;
	// Mode 2 Grass: flutter on +X/+Z weighted by the wind-direction axes.
	vec3 m_Grass252_g499 = FUNC_vertexPos123_g499
		+ vec3(flutter * VAR_xLerp83_g499, 0.0, flutter * VAR_zLerp95_g499);
	vec3 m_None252_g499 = FUNC_vertexPos123_g499;
	vec3 OUT_Leafs262_g499 = m_None252_g499;
	if (int(mSwitch) == 0) {
		OUT_Leafs262_g499 = m_Leaves252_g499;
	}
	if (int(mSwitch) == 1) {
		OUT_Leafs262_g499 = m_Palm252_g499;
	}
	if (int(mSwitch) == 2) {
		OUT_Leafs262_g499 = m_Grass252_g499;
	}
	// WorldToObject with w=0, ABSOLUTE replace.
	VERTEX = (inverse(MODEL_MATRIX) * vec4(OUT_Leafs262_g499, 0.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Unity frag(), lines 607-666 + clip (692-694) + SurfaceData +
	// UniversalFragmentPBR + the LIVE _TRANSLUCENCY_ASE tail.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);
	vec2 uv_MainTex = UV * _MainTex_ST.xy + _MainTex_ST.zw;
	vec4 tex2DNode13 = texture(_MainTex, uv_MainTex);
	vec4 VAR_Albedo101 = _Color * tex2DNode13;
	// HSV per-instance color variation (hue shifted by vertex color G).
	vec3 hsv = rgbToHSV(VAR_Albedo101.rgb);
	hsv.x += ((COLOR.g - 0.5) * _ColorVariation + _Hue);
	hsv.y *= _Saturation;
	hsv.z *= _Value;
	vec4 OUT_Albedo254 = mix(vec4(hsvToRGB(hsv), 0.0), VAR_Albedo101, _ColorShifting);
	vec2 uv_BumpMap = UV * _BumpMap_ST.xy + _BumpMap_ST.zw;
	vec3 OUT_Normal255 = aseUnpackNormal(texture(_BumpMap, uv_BumpMap).rgb, _BumpScale);
	float OUT_Smoothness50 = mix(0.0, tex2DNode13.r, _Glossiness);
	float OUT_AO44 = mix(1.0, COLOR.a, _OcclusionStrength);
	float OUT_Alpha46 = tex2DNode13.a;

	ALBEDO = OUT_Albedo254.rgb;   // float3 Albedo
	NORMAL_MAP = OUT_Normal255 * 0.5 + 0.5;   // tangent-space -> engine TBN
	METALLIC = _Metallic;   // float Metallic
	ROUGHNESS = 1.0 - OUT_Smoothness50;   // Smoothness -> roughness inverse
	AO = OUT_AO44;   // float Occlusion
	BACKLIGHT = OUT_Albedo254.rgb * OUT_AO44;   // _TRANSLUCENCY_ASE folded (kobold approximation)
	// Emission = 0 and Occlusion = 1... AO is written above.
	// Unity clip(Alpha - _Cutoff) under OPAQUE blending: explicit discard
	// (ALPHA writes would force Godot's transparent pipeline — the GPU-reset
	// incident lesson). Never write the ALPHA builtin here.
	if (OUT_Alpha46 < _Cutoff) {
		discard;
	}
}