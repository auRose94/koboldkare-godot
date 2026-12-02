// Port of Unity "Bark URP" (Assets/KoboldKare/Shaders/Bark URP.shader) — the
// tree TRUNK material: metallic PBR with wind sway. The vertex stage rotates
// the world-space vertex around the object base by a wind angle driven by a
// per-object hashed random phase, a turbulence term, and vertex color RED
// (stiffness), then replaces the vertex (ASE_ABSOLUTE mode).
//
// Scope: Forward pass only. ShadowCaster/DepthOnly passes run the same vertex
// chain in Unity — Godot's shadow pass runs this vertex() too, matching.
//
// LIVE branches: _NORMALMAP + _NORMAL_DROPOFF_TS (scale = _BumpScale),
// ASE_FOG (Godot env fog), ASE_ABSOLUTE_VERTEX_POS (replace).
// DEAD branches dropped: no _EMISSION (Emission = 0), no _ALPHATEST_ON
// (Alpha = 1), no _SPECULAR_SETUP (metallic workflow, Specular dead),
// transmission/translucency/refraction/clearcoat/_DBUFFER,
// LOD_FADE_CROSSFADE, tessellation boilerplate.
//
// Translation notes:
// - WIND (g23 helper chain, verbatim): worldV = ObjectToWorld * (vertex, w=0)
//   (rotation only — the sway is around the object base); per-object random
//   phase from the classic sin-hash of the object origin's world XZ; angle =
//   WindStrength * (1 + sin(randomTime*2 + turbulence - worldV.z/50 -
//   COLOR.r/20)) * sqrt(COLOR.r) * 0.2 * _WindPulse; the vertex is then
//   rotated (SinA/CosA mixing of x/y/z) and lerped along the wind direction
//   axes, converted back with WorldToObject (w=0), and REPLACED.
// - DirectionalEquation: d = _WindDirection in degrees -> radians; xL =
//   cos(d) + 1/2, zL = sin(d) + 1/2 — HLSL `1 / 2` is INTEGER DIVISION = 0,
//   so both offsets are no-ops (Unity quirk, kept as a comment); returns
//   (zL, xL) = (sin(d), cos(d)).
// - Wind globals: _WindStrength/_RandomWindOffset/_WindPulse/_WindDirection
//   are Unity GLOBAL floats (Shader.SetGlobalFloat, fed by the game's wind
//   system — not URP). Ported as Godot `global uniform float` registered by
//   the URPGlobals autoload with default 0 — wind is inert until the game
//   feeds values, exactly like an un-fed Unity global.
// - _GlobalWindInfluence IS a material property (Range 0-1, default 1).
// - Fragment: Albedo = albedo tex x _Color; Normal = UnpackNormalScale
//   (_BumpScale) + z lerp; Smoothness = lerp(0, albedoTex.r, _Glossiness);
//   AO = lerp(1, COLOR.a, _OcclusionStrength) -> Godot AO; Metallic scalar.
//   Alpha = 1 (no clip). Blend One Zero + ZWrite On + Cull Back + opaque
//   queue are Godot defaults. No ALPHA writes (opaque pipeline).
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing
//   (see emissive_basic header for the lit-template rationale).
// - Dead Unity plumbing dropped: tessellation, LOD_FADE_CROSSFADE, _DBUFFER,
//   transmission/translucency/clearcoat blocks, terrain-perpixel-normal.
shader_type spatial;

global uniform vec4 _TimeParameters;   // (t, sin(t), cos(t)) — fed by the URPGlobals autoload
global uniform float _WindStrength = 0.0;      // game-fed wind globals (URPGlobals)
global uniform float _RandomWindOffset = 0.0;
global uniform float _WindPulse = 0.0;
global uniform float _WindDirection = 0.0;     // degrees

uniform vec4 _Color = vec4(1.0, 1.0, 1.0, 0.0);
uniform sampler2D _MainTex : source_color;
uniform sampler2D _BumpMap : hint_normal;
uniform float _BumpScale = 1.0;
uniform float _OcclusionStrength = 0.6;   // Range(0, 1)
uniform float _Metallic = 0.0;            // Range(0, 1)
uniform float _Glossiness = 0.0;          // Range(0, 1)
uniform float _GlobalWindInfluence = 1.0; // Range(0, 1)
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

void vertex() {
	// Unity VertexFunction() g23 helper chain: wind rotation around the base.
	float t = _TimeParameters.x;
	vec3 worldV = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;   // w=0: rotation-only
	float VAR_WindStrength43_g23 = _WindStrength * _GlobalWindInfluence;
	vec2 objectXZ = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	float dotResult2_g24 = dot(objectXZ, vec2(12.9898, 78.233));
	float lerpResult8_g24 = mix(0.8, (_RandomWindOffset / 2.0 + 0.9), fract(sin(dotResult2_g24) * 43758.55));
	float VAR_RandomTime16_g23 = (t * 0.05) * lerpResult8_g24;
	float FUNC_Turbulence36_g23 = sin(VAR_RandomTime16_g23 * 40.0 - worldV.z / 15.0) * 0.5;
	float FUNC_Angle73_g23 = VAR_WindStrength43_g23
		* (1.0 + sin(VAR_RandomTime16_g23 * 2.0 + FUNC_Turbulence36_g23
			- worldV.z / 50.0 - COLOR.r / 20.0))
		* sqrt(COLOR.r) * 0.2 * _WindPulse;
	float VAR_SinA80_g23 = sin(FUNC_Angle73_g23);
	float VAR_CosA78_g23 = cos(FUNC_Angle73_g23);
	// DirectionalEquation: d = degrees->radians; xL = cos(d) + 1/2, zL =
	// sin(d) + 1/2 — HLSL 1/2 is integer division = 0 (no-op quirk, kept);
	// returns float2(zL, xL). Unity then reads break165.x (= zL!) as the
	// X-axis lerp weight and break165.y (= xL) as the Z weight — misleading
	// names, kept verbatim.
	float d = _WindDirection * 0.0174532924;
	vec2 break165_g23 = vec2(sin(d), cos(d));
	float VAR_xLerp83_g23 = break165_g23.x;
	float VAR_zLerp95_g23 = break165_g23.y;
	vec3 break98_g23 = worldV;
	float lerpResult118_g23 = mix(worldV.x, (worldV.y * VAR_SinA80_g23 + worldV.x * VAR_CosA78_g23), VAR_xLerp83_g23);
	float lerpResult120_g23 = mix(worldV.z, (worldV.y * VAR_SinA80_g23 + worldV.z * VAR_CosA78_g23), VAR_zLerp95_g23);
	vec3 vertexWorld = vec3(lerpResult118_g23,
		(worldV.y * VAR_CosA78_g23 - worldV.z * VAR_SinA80_g23),
		lerpResult120_g23);
	// WorldToObject with w=0: rotation-only back into object space.
	vec3 objectPos = (inverse(MODEL_MATRIX) * vec4(vertexWorld, 0.0)).xyz;
	VERTEX = objectPos;   // ASE_ABSOLUTE_VERTEX_POS: replace
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Unity frag(), lines 553-570 + SurfaceData + UniversalFragmentPBR.
	vec3 worldNormal = normalize(world_normal);
	vec3 worldViewDirection = safeNormalize(CAMERA_POSITION_WORLD - world_pos);
	vec2 uv_MainTex = UV * _MainTex_ST.xy + _MainTex_ST.zw;
	vec4 VAR_AlbedoTexture132 = texture(_MainTex, uv_MainTex);
	vec4 OUT_Albedo215 = VAR_AlbedoTexture132 * _Color;
	vec2 uv_BumpMap = UV * _BumpMap_ST.xy + _BumpMap_ST.zw;
	vec3 OUT_Normal210 = aseUnpackNormal(texture(_BumpMap, uv_BumpMap).rgb, _BumpScale);
	float OUT_Smoothness105 = mix(0.0, VAR_AlbedoTexture132.r, _Glossiness);
	float OUT_AO204 = mix(1.0, COLOR.a, _OcclusionStrength);

	ALBEDO = OUT_Albedo215.rgb;   // float3 Albedo
	NORMAL_MAP = OUT_Normal210 * 0.5 + 0.5;   // tangent-space -> engine TBN
	METALLIC = _Metallic;   // float Metallic
	ROUGHNESS = 1.0 - OUT_Smoothness105;   // Smoothness -> roughness inverse
	AO = OUT_AO204;   // float Occlusion
	// Emission = 0 (unwritten); Alpha = 1, no _ALPHATEST_ON clip (no ALPHA write).
}