// Port of Unity "WaterBlob" (Assets/KoboldKare/Shaders/WaterBlob.shader) — the
// fluid blob material: an unlit liquid look whose flow texture is anchored to
// the blob's object ORIGIN projected to screen (so the texture sticks to the
// blob as it moves through the world), distorted by two time-scrolled 2D
// simplex noise layers, whitened toward the rim by an unsaturated fresnel plus
// texture/matcap red channels — and a vertex wobble that displaces vertices
// along the CAMERA's right/up axes in OBJECT space (screen-space wobble that
// survives object rotation).
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly
// passes are pipeline plumbing Godot handles internally or ignores — Godot's
// shadow pass runs the same vertex wobble, matching Unity's ShadowCaster.
//
// Translation notes:
// - UNLIT: the Unity frag ends in `return half4(Color, Alpha)` with no PBR
//   block -> unshaded ALBEDO slot. Blend One Zero + ZWrite On + Cull Back +
//   opaque queue are Godot defaults; no defines at all (no fog).
// - FLOW UV (the g4/g5 helper chain, computed in BOTH Unity stages — ported the
//   same way): Unity projects the object origin (TransformObjectToHClip(0,0,0))
//   to screen via ComputeScreenPos, and blends the fragment's screen uv with it
//   weighted by distance(origin, camera): flowUV = lerp-ish (screenUV -
//   originUV) * distance + originUV. Far away the flow un-anchors into plain
//   screen-space; up close it sticks to the object. NOTE: Unity mixes the
//   NORMALIZED fragment screen uv with the UNNORMALIZED ComputeScreenPos of the
//   origin (clip.w left in the vec4) — replicated verbatim (origin keeps the
//   raw half-NDC form; only .xy is consumed so the w mismatch is dead data).
//   Godot NDC->uv convention vs SCREEN_UV: if the flow runs vertically mirrored
//   in-game, negate origin_screen_raw.y — flagged for runtime verification.
// - NOISE: ASE SimplePerlin2D (source lines 241-267, verbatim; mod2D289
//   float3/float2 overloads split into _3/_2 for Godot's no-overload rule).
//   Two layers scrolled by _TimeParameters.x (raw seconds, URPGlobals-fed),
//   differenced and scaled by 0.25 -> distortion. Recomputed per stage exactly
//   like Unity.
// - VERTEX WOBBLE (live, ADDITIVE — no ASE_ABSOLUTE_VERTEX_POS): the object's
//   origin clip projection via PROJECTION_MATRIX * MODELVIEW_MATRIX; the
//   distortion displaces vertices along the camera right/up axes TRANSFORMED
//   INTO OBJECT SPACE (mul(worldToObject, cameraToWorld) columns) — Godot:
//   inverse(MODEL_MATRIX) * INV_VIEW_MATRIX. Verbatim cross-wiring kept: right
//   axis is scaled by the noise Y, up axis by the noise X.
// - Matcap: the tanToWorld rows dotted with (0,0,1) reduce to the WORLD
//   geometric normal itself, so the cum_stream-style camera-basis matcap UV
//   runs on the plain world normal (no tangent frame needed).
// - Fresnel: 0.0 + _Scale * pow(1.0 - NdotV, _Power) — UNSATURATED like the
//   rest of the family; the lerp t is saturated (clamped), matching Unity.
//   _Power defaults to 0, so the non-integer-power-of-negative case Unity also
//   has is dormant by default — left unguarded verbatim.
// - _Matcap's Unity default is "black" (its .r adds 0 unless assigned).
// - Engine-managed: nothing else — this shader needs no lights, shadows, or
//   environment in either engine.
shader_type spatial;
render_mode unshaded;

global uniform vec4 _TimeParameters;   // (t, sin(t), cos(t)) — fed by the URPGlobals autoload

uniform vec4 _FluidColor = vec4(0.0, 0.597724, 1.0, 1.0);
uniform sampler2D _TextureSample0 : source_color;
uniform float _Power = 0.0;   // Range(0, 100)
uniform float _Scale = 0.0;   // Range(0, 100)
uniform sampler2D _Matcap : source_color;   // Unity default "black"

varying vec2 origin_screen_raw;   // Unity computeScreenPos of the object ORIGIN (unnormalized)
varying vec3 world_pos;
varying vec3 world_normal;

// ASE SimplePerlin2D (source lines 241-267, verbatim structure).
vec2 mod2D289_2(vec2 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
vec3 mod2D289_3(vec3 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
vec3 permute2D(vec3 x) { return mod2D289_3(((x * 34.0) + 1.0) * x); }
float snoise2D(vec2 v) {
	const vec4 C = vec4(0.211324865405187, 0.366025403784439, -0.577350269189626, 0.024390243902439);
	vec2 i = floor(v + dot(v, C.yy));
	vec2 x0 = v - i + dot(i, C.xx);
	vec2 i1 = (x0.x > x0.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
	vec4 x12 = x0.xyxy + C.xxzz;
	x12.xy -= i1;
	i = mod2D289_2(i);
	vec3 p = permute2D(permute2D(i.y + vec3(0.0, i1.y, 1.0)) + i.x + vec3(0.0, i1.x, 1.0));
	vec3 m = max(vec3(0.5) - vec3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), vec3(0.0));
	m = m * m;
	m = m * m;
	vec3 x = 2.0 * fract(p * C.www) - 1.0;
	vec3 h = abs(x) - 0.5;
	vec3 ox = floor(x + 0.5);
	vec3 a0 = x - ox;
	m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);
	vec3 g;
	g.x = a0.x * x0.x + h.x * x0.y;
	g.yz = a0.yz * x12.xz + h.yz * x12.yw;
	return 130.0 * dot(m, g);
}

// The g4 noise chain: two noise layers scrolled by t*2 on x/y, differenced.
vec2 noise_distortion(vec2 flowUV, float t) {
	float simplePerlin2D53 = snoise2D(vec2(flowUV.x + t * 2.0, flowUV.y)) * 0.5 + 0.5;
	float simplePerlin2D54 = snoise2D(vec2(flowUV.x, flowUV.y + t * 2.0)) * 0.5 + 0.5;
	return vec2(simplePerlin2D53 - 0.5, simplePerlin2D54 - 0.5) * vec2(0.25, 0.25);
}

void vertex() {
	// Unity VertexFunction(): origin screen projection, distance scalar, noise,
	// and the camera-axis displacement (recomputed per stage like Unity).
	vec4 originClip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec3 originNDC = originClip.xyz / originClip.w;
	origin_screen_raw = vec2(originNDC.x * 0.5 + 0.5, originNDC.y * 0.5 + 0.5);
	float vertexToFrag18_g4 = distance((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, CAMERA_POSITION_WORLD);

	vec4 clipPos = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 screenNorm = clipPos.xy / clipPos.w * 0.5 + 0.5;
	vec2 temp_output_52_0 = ((vec4(screenNorm, 0.0, 1.0) - vec4(origin_screen_raw, 0.0, 1.0)) * vertexToFrag18_g4
		+ vec4(origin_screen_raw, 0.0, 1.0)).xy;
	vec2 break79 = noise_distortion(temp_output_52_0, _TimeParameters.x);

	// mul(worldToObject, cameraToWorld) columns -> camera right/up in OBJECT space.
	mat4 camToObject = inverse(MODEL_MATRIX) * INV_VIEW_MATRIX;
	vec3 vertexValue = (camToObject * vec4(1.0, 0.0, 0.0, 0.0)).xyz * break79.y
		+ (camToObject * vec4(0.0, 1.0, 0.0, 0.0)).xyz * break79.x;
	VERTEX += vertexValue;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;   // TransformObjectToWorldNormal (undisplaced, like Unity)
}

void fragment() {
	// Unity frag(), lines 449-494 + `return half4(Color, Alpha)`.
	float t = _TimeParameters.x;
	vec3 ase_worldNormal = world_normal;   // packed normalized; Unity does not renormalize
	vec3 ase_worldViewDir = normalize((CAMERA_POSITION_WORLD - world_pos));
	float fresnelNdotV1 = dot(ase_worldNormal, ase_worldViewDir);
	float fresnelNode1 = (0.0 + _Scale * pow(1.0 - fresnelNdotV1, _Power));

	float vertexToFrag18_g4 = distance((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, CAMERA_POSITION_WORLD);
	vec2 temp_output_52_0 = ((vec4(SCREEN_UV, 0.0, 1.0) - vec4(origin_screen_raw, 0.0, 1.0)) * vertexToFrag18_g4
		+ vec4(origin_screen_raw, 0.0, 1.0)).xy;
	vec2 appendResult24 = vec2(temp_output_52_0.x, temp_output_52_0.y + t);
	vec2 temp_output_66_0 = noise_distortion(temp_output_52_0, t);

	// Matcap UV on the world geometric normal (tanToWorld * (0,0,1) == world normal).
	vec3 normalizeResult27_g13 = normalize(ase_worldViewDir);
	vec3 viewToWorldDir6_g12 = normalize((INV_VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 normalizeResult31_g13 = normalize(viewToWorldDir6_g12);
	vec3 normalizeResult29_g13 = normalize(cross(normalizeResult27_g13, normalizeResult31_g13));
	float dotResult10_g12 = dot(normalizeResult29_g13, ase_worldNormal);
	float dotResult11_g12 = dot(cross(normalizeResult29_g13, normalizeResult27_g13), ase_worldNormal);
	vec2 appendResult12_g12 = vec2(dotResult10_g12, dotResult11_g12);

	vec4 lerpResult5 = mix(_FluidColor, vec4(1.0, 1.0, 1.0, 1.0), clamp(
		fresnelNode1
		+ texture(_TextureSample0, (appendResult24 + temp_output_66_0)).r
		+ texture(_Matcap, ((appendResult12_g12 * vec2(0.5, 0.5)) + vec2(0.5, 0.5))).r,
		0.0, 1.0));

	vec3 Color = lerpResult5.rgb;
	ALBEDO = Color;   // return half4(Color, Alpha) under unshaded
}