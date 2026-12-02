// Port of Unity "FuseDissolver" (Assets/KoboldKare/Shaders/FuseDissolver.shader)
// — opaque metallic PBR with a plane + 3D-simplex-noise dissolve cutout: alpha
// = baseMap.a * (_PlaneOffset + dot(_PlaneDirection, localVertex) + (noise-0.5)),
// clipped at 0.5. The plane dot and the noise run in OBJECT space (Unity packs
// the raw local vertex position into the ase_texcoord9 interpolator), so the cut
// rotates with the mesh — same here via a local-position varying.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// DepthNormals/Meta passes are pipeline plumbing Godot handles internally or
// ignores (its shadow pass runs the same discard, matching Unity's ShadowCaster).
//
// LIVE branches: _ALPHATEST_ON (clip(Alpha - 0.5) -> ALPHA_SCISSOR_THRESHOLD),
// _NORMALMAP + _NORMAL_DROPOFF_TS (tangent bump, scale 1 -> NORMAL_MAP), _EMISSION
// (emission map rgb; no _EmissionColor multiply in the graph), ASE_FOG (Godot
// applies its own environment fog).
// DEAD branches dropped: no _SPECULAR_SETUP (metallic workflow, Specular dead),
// _ALPHAPREMULTIPLY_ON/_DBUFFER/LOD_FADE_CROSSFADE; tessellation never compiled.
//
// Translation notes:
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - MetallicSmoothnessMap is linear data: Metallic = .r, Smoothness = .a ->
//   ROUGHNESS = 1 - a. Occlusion = 1 (unwritten). No _SPECULAR_SETUP ->
//   SPECULAR stays at its 0.5 default.
// - snoise is ASE's SimplePerlin3D (the Ashima 3D simplex variant ASE ships),
//   extracted verbatim from the source file lines 294-337. Godot's shader
//   language has NO function overloading, so the float3/float4 mod3D289 pair is
//   split into mod3D289_3/mod3D289_4; scalar-vector broadcast works for
//   arithmetic but step/max get explicit vec4(...) scalars per the established
//   translation rules.
// - _PlaneDirection is declared float3 in the Unity HLSL (line 267) despite the
//   float4 Properties default — ported as vec3.
// - Vertex stage is passthrough (vertexValue = 0); the object-space position is
//   carried to the fragment stage in a varying, matching Unity's texcoord9
//   packing of v.vertex.
// - Engine-managed approximations: bakedGI / SH sampling / vertexLighting / fog /
//   shadow plumbing (see emissive_basic header for the full lit-template rationale).
shader_type spatial;

uniform vec3 _PlaneDirection = vec3(0.0, 1.0, 0.0);
uniform float _NoiseScale = 1.0;    // Range(0.1, 10)
uniform sampler2D _BaseMap : source_color;
uniform float _PlaneOffset = 0.0;   // Range(-30, 30)
uniform sampler2D _NormalMap : hint_normal;
uniform sampler2D _EmissionMap : source_color;
uniform sampler2D _MetallicSmoothnessMap;   // linear data: R metallic, A smoothness
uniform vec4 _BaseMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _NormalMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _EmissionMap_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MetallicSmoothnessMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

varying vec3 local_pos;   // Unity ase_texcoord9 = v.vertex (object space)

// ASE SimplePerlin3D support (source lines 294-299, verbatim).
float mod3D289_3(float x3) { return x3 - floor(x3 / 289.0) * 289.0; }
vec3 mod3D289_3(vec3 x) { return x - floor(x / 289.0) * 289.0; }
vec4 mod3D289_4(vec4 x) { return x - floor(x / 289.0) * 289.0; }
vec4 permute(vec4 x) { return mod3D289_4((x * 34.0 + 1.0) * x); }
vec4 taylorInvSqrt(vec4 r) { return 1.79284291400159 - r * 0.85373472095314; }

// ASE SimplePerlin3D (source lines 300-337, verbatim structure).
float snoise(vec3 v) {
	const vec2 C = vec2(1.0 / 6.0, 1.0 / 3.0);
	vec3 i = floor(v + dot(v, vec3(C.y)));
	vec3 x0 = v - i + dot(i, vec3(C.x));
	vec3 g = step(x0.yzx, x0.xyz);
	vec3 l = 1.0 - g;
	vec3 i1 = min(g.xyz, l.zxy);
	vec3 i2 = max(g.xyz, l.zxy);
	vec3 x1 = x0 - i1 + vec3(C.x);
	vec3 x2 = x0 - i2 + vec3(C.y);
	vec3 x3 = x0 - 0.5;
	i = mod3D289_3(i);
	vec4 p = permute(permute(permute(
		i.z + vec4(0.0, i1.z, i2.z, 1.0))
		+ i.y + vec4(0.0, i1.y, i2.y, 1.0))
		+ i.x + vec4(0.0, i1.x, i2.x, 1.0));
	vec4 j = p - 49.0 * floor(p / 49.0);
	vec4 x_ = floor(j / 7.0);
	vec4 y_ = floor(j - 7.0 * x_);
	vec4 x = (x_ * 2.0 + 0.5) / 7.0 - 1.0;
	vec4 y = (y_ * 2.0 + 0.5) / 7.0 - 1.0;
	vec4 h = 1.0 - abs(x) - abs(y);
	vec4 b0 = vec4(x.xy, y.xy);
	vec4 b1 = vec4(x.zw, y.zw);
	vec4 s0 = floor(b0) * 2.0 + 1.0;
	vec4 s1 = floor(b1) * 2.0 + 1.0;
	vec4 sh = -step(h, vec4(0.0));
	vec4 a0 = b0.xzyw + s0.xzyw * sh.xxyy;
	vec4 a1 = b1.xzyw + s1.xzyw * sh.zzww;
	vec3 g0 = vec3(a0.xy, h.x);
	vec3 g1 = vec3(a0.zw, h.y);
	vec3 g2 = vec3(a1.xy, h.z);
	vec3 g3 = vec3(a1.zw, h.w);
	vec4 norm = taylorInvSqrt(vec4(dot(g0, g0), dot(g1, g1), dot(g2, g2), dot(g3, g3)));
	g0 *= norm.x;
	g1 *= norm.y;
	g2 *= norm.z;
	g3 *= norm.w;
	vec4 m = max(vec4(0.6) - vec4(dot(x0, x0), dot(x1, x1), dot(x2, x2), dot(x3, x3)), vec4(0.0));
	m = m * m;
	m = m * m;
	vec4 px = vec4(dot(x0, g0), dot(x1, g1), dot(x2, g2), dot(x3, g3));
	return 42.0 * dot(m, px);
}

void vertex() {
	local_pos = VERTEX;   // o.ase_texcoord9 = v.vertex — passthrough stage
}

void fragment() {
	// Unity frag(), lines 561-584 + clip (625-627) + SurfaceData + UniversalFragmentPBR.
	vec2 uv_BaseMap = UV * _BaseMap_ST.xy + _BaseMap_ST.zw;
	vec4 tex2DNode9 = texture(_BaseMap, uv_BaseMap);
	vec2 uv_NormalMap = UV * _NormalMap_ST.xy + _NormalMap_ST.zw;
	vec2 uv_EmissionMap = UV * _EmissionMap_ST.xy + _EmissionMap_ST.zw;
	vec2 uv_MetallicSmoothnessMap = UV * _MetallicSmoothnessMap_ST.xy + _MetallicSmoothnessMap_ST.zw;
	vec4 tex2DNode12 = texture(_MetallicSmoothnessMap, uv_MetallicSmoothnessMap);

	float dotResult6 = dot(_PlaneDirection, local_pos);
	float simplePerlin3D1 = snoise(local_pos * _NoiseScale);
	simplePerlin3D1 = simplePerlin3D1 * 0.5 + 0.5;

	ALBEDO = tex2DNode9.rgb;   // float3 Albedo
	NORMAL_MAP = texture(_NormalMap, uv_NormalMap).rgb;   // UnpackNormalScale(tex, 1.0)
	EMISSION = texture(_EmissionMap, uv_EmissionMap).rgb;   // float3 Emission
	METALLIC = tex2DNode12.r;   // float Metallic
	ROUGHNESS = 1.0 - tex2DNode12.a;   // Smoothness = tex2DNode12.a -> roughness inverse
	// Occlusion = 1 (unwritten); SPECULAR stays at default (no _SPECULAR_SETUP).
	// Unity clip(Alpha - 0.5) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (clamp(tex2DNode9.a * (_PlaneOffset + dotResult6 + (simplePerlin3D1 - 0.5)), 0.0, 1.0) < 0.5) {
		discard;
	}
}