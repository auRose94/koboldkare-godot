// Port of Unity "GoldDissolve" (Assets/KoboldKare/Shaders/GoldDissolve.shader)
// — the dissolve twin of FuseDissolver, but noise-only (no plane term): gold
// metallic surface whose per-vertex 3D simplex noise (sampled in OBJECT space)
// both clips the surface (Alpha = noise, threshold = _DissolveProgress) and
// drives the gold edge glow — emission lerps from black to HDR _Color1 across a
// remapped noise band around the dissolve front.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// Meta passes are pipeline plumbing Godot handles internally or ignores (its
// shadow pass runs the same discard, matching Unity's ShadowCaster).
//
// LIVE branches: _ALPHATEST_ON (clip(Alpha - _DissolveProgress) ->
// ALPHA_SCISSOR_THRESHOLD), _EMISSION (gold edge glow), ASE_FOG (Godot applies
// its own environment fog), _RECEIVE_SHADOWS_OFF (no Godot shader-level
// receive-shadow toggle — documented approximation).
// DEAD branches dropped: no _NORMALMAP (Normal output is (0,0,1), geometric
// normals used), no _SPECULAR_SETUP (metallic workflow; Specular dead),
// _ALPHAPREMULTIPLY_ON/_DBUFFER/LOD_FADE_CROSSFADE; tessellation never compiled.
//
// Translation notes:
// - Noise is ASE's SimplePerlin3D sampled at localVertex * 0.5 (object space —
//   Unity packs v.vertex into the ase_texcoord8 interpolator; same local_pos
//   varying pattern as fuse_dissolver). The snoise block is identical to
//   fuse_dissolver.gdshader (extracted verbatim from FuseDissolver.shader, where
//   GoldDissolve ships the identical function; mod3D289 split into _3/_4 for
//   Godot's no-overload rule).
// - Edge-glow remap: emission t = saturate(((1 - noise) - (1-p - 0.3p)) /
//   ((1-p + 0.2) - (1-p - 0.3p))) — the ASE remap node's raw form, kept
//   un-simplified so the arithmetic stays auditable against the source.
// - Metallic = 1.0, Smoothness = 0.8 -> ROUGHNESS = 0.2, Albedo = _Color0.rgb,
//   Emission = edge glow (HDR _Color1). Occlusion = 1 (unwritten).
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Vertex stage is passthrough.
// - Engine-managed approximations: bakedGI / SH sampling / vertexLighting / fog /
//   shadow plumbing (see emissive_basic header for the full lit-template rationale).
shader_type spatial;

uniform vec4 _Color0 = vec4(1.0, 0.9119068, 0.4009434, 1.0);
uniform vec4 _Color1 = vec4(1.0, 0.9119068, 0.4009434, 1.0);   // [HDR]
uniform float _DissolveProgress = 0.5;   // Range(0, 1)

varying vec3 local_pos;   // Unity ase_texcoord8 = v.vertex (object space)

// ASE SimplePerlin3D support (FuseDissolver.shader lines 294-299, verbatim).
float mod3D289_3(float x3) { return x3 - floor(x3 / 289.0) * 289.0; }
vec3 mod3D289_3(vec3 x) { return x - floor(x / 289.0) * 289.0; }
vec4 mod3D289_4(vec4 x) { return x - floor(x / 289.0) * 289.0; }
vec4 permute(vec4 x) { return mod3D289_4((x * 34.0 + 1.0) * x); }
vec4 taylorInvSqrt(vec4 r) { return 1.79284291400159 - r * 0.85373472095314; }

// ASE SimplePerlin3D (FuseDissolver.shader lines 300-337, verbatim structure).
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
	local_pos = VERTEX;   // o.ase_texcoord8 = v.vertex — passthrough stage
}

void fragment() {
	// Unity frag(), lines 541-555 + clip (571-573) + SurfaceData + UniversalFragmentPBR.
	float simplePerlin3D1 = snoise(local_pos * 0.5);
	simplePerlin3D1 = simplePerlin3D1 * 0.5 + 0.5;
	float temp_output_32_0 = (1.0 - _DissolveProgress);
	vec4 lerpResult22 = mix(vec4(0.0, 0.0, 0.0, 0.0), _Color1, clamp(
		(0.0 + ((1.0 - simplePerlin3D1) - (temp_output_32_0 - (0.3 * _DissolveProgress)))
			* (1.0 - 0.0)
			/ ((temp_output_32_0 + 0.2) - (temp_output_32_0 - (0.3 * _DissolveProgress)))),
		0.0, 1.0));

	ALBEDO = _Color0.rgb;   // float3 Albedo
	// Normal = (0,0,1): no _NORMALMAP, geometric normals — nothing written.
	EMISSION = lerpResult22.rgb;   // float3 Emission (gold edge glow)
	METALLIC = 1.0;   // float Metallic
	ROUGHNESS = 1.0 - 0.8;   // Smoothness = 0.8 -> roughness inverse
	// Occlusion = 1 (unwritten); SPECULAR stays at default (no _SPECULAR_SETUP).
	// Unity clip(Alpha - _DissolveProgress) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (simplePerlin3D1 < _DissolveProgress) {
		discard;
	}
}