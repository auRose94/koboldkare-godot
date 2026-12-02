// Port of Unity "CloudCover" (Assets/KoboldKare/Clouds/CloudCover.shader) — the
// storm sky dome: world-space 3D noise (scrolling up over time) shapes the
// clouds, vertices "broil" by displacing along their normals scaled by the
// noise minus _Spikyness, then flatten toward a projected line along the world
// DOWN axis (the flat cloud-deck bottom), colored by two hardcoded gray
// gradients lerped by _Wrath (storm mode), with lightning emission: a 2D noise
// flicker gated by sin(originY + t) crossing _LightningInterval, scaled by the
// squared cloud noise.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly passes are pipeline plumbing
// Godot handles internally or ignores.
//
// LIVE branches: _EMISSION (lightning), _NORMALMAP defined but the graph writes
// Normal = (0,0,1) — the tangent transform of that IS the geometric normal, so
// nothing is written to NORMAL_MAP (Godot's default normal applies). ASE_FOG
// (Godot env fog). ASE_ABSOLUTE_VERTEX_POS IS DEFINED -> the vertex is REPLACED.
// DEAD branches dropped: no _ALPHATEST_ON (Alpha = 1), no _SPECULAR_SETUP
// (metallic workflow), _DBUFFER/LOD_FADE_CROSSFADE, tessellation boilerplate.
//
// Translation notes:
// - The 3D noise runs in BOTH stages in Unity (vertex on the PRE-displacement
//   world position, fragment on the tSpace world position = post-displacement)
//   — kept faithful: vertex uses pre-displacement world pos, fragment uses the
//   world_pos varying. ASE SimplePerlin3D + SimplePerlin2D verbatim (the same
//   text as fuse_dissolver/water_blob; mod3D289/mod2D289 overload splits).
// - Flatten helper (g1): world DOWN direction transformed INTO object space
//   (WorldToObject * (0,-1,0,0)); the vertex lerps between the broil position
//   and its projection onto the line through down*0.3 along down, weighted by
//   saturate(dot(v - down*0.3, down)). Recomputed in the fragment on the packed
//   pre-displacement vertex (carried as a varying) for the color weighting.
// - Gradients (hardcoded, Unity Sample semantics — linear, clamped):
//   gradient58 colors (0.5471698 gray)@0 -> (0.8301887 gray)@1; gradient20
//   (0.2358491 gray)@0 -> (0.5 gray)@1; both alphas constant 1.
//   gradient_alpha would be constant 1, so only the color ramps matter.
// - Lightning: snoise2D(t*2, t*2) * remap(saturate(sin(t + originWorldY) -
//   _LightningInterval) / (1 - _LightningInterval)) * 0.5 * noise3D^2, lerped
//   from 0 by _Wrath -> EMISSION (grayscale).
// - Metallic 0, Smoothness 0 -> ROUGHNESS 1; Alpha = 1 (no clip). Blend One
//   Zero + ZWrite On + Cull Back are Godot defaults.
// - Engine-managed: bakedGI / SH / vertexLighting / fog / shadow plumbing.
shader_type spatial;

global uniform vec4 _TimeParameters;   // fed by the URPGlobals autoload

uniform float _CloudSize = 0.2;          // Range(0, 1)
uniform float _BroilSize = 0.5;          // Range(0, 1)
uniform float _LightningInterval = 0.75; // Range(0, 1)
uniform float _Spikyness = 0.0;          // Range(0, 1)
uniform float _Wrath = 0.0;              // Range(0, 1)

varying vec3 world_pos;        // post-displacement world position (Unity tSpace)
varying vec3 world_normal;
varying vec3 local_vertex;     // Unity ase_texcoord7 = v.vertex, PRE-displacement

// ASE SimplePerlin3D (identical text to fuse_dissolver.gdshader).
float mod3D289_3(float x3) { return x3 - floor(x3 / 289.0) * 289.0; }
vec3 mod3D289_3(vec3 x) { return x - floor(x / 289.0) * 289.0; }
vec4 mod3D289_4(vec4 x) { return x - floor(x / 289.0) * 289.0; }
vec4 permute(vec4 x) { return mod3D289_4((x * 34.0 + 1.0) * x); }
vec4 taylorInvSqrt(vec4 r) { return 1.79284291400159 - r * 0.85373472095314; }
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

// ASE SimplePerlin2D (identical text to water_blob.gdshader).
vec2 mod2D289_2(vec2 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
vec3 permute2D(vec3 x) { return mod3D289_3(((x * 34.0) + 1.0) * x); }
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

// Gradients 58/20 — gray ramps, piecewise-linear + clamped (Unity Sample).
float gradient58_color(float t) {
	return mix(0.5471698, 0.8301887, clamp(t, 0.0, 1.0));
}
float gradient20_color(float t) {
	return mix(0.2358491, 0.5, clamp(t, 0.0, 1.0));
}

void vertex() {
	// Unity VertexFunction(): broil + flatten, ABSOLUTE replace.
	vec3 ase_worldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = _TimeParameters.x;
	vec4 appendResult16 = vec4(ase_worldPos.x, ase_worldPos.y + t, ase_worldPos.z, 0.0);
	float simplePerlin3D8 = snoise(appendResult16.xyz * _CloudSize) * 0.5 + 0.5;
	float temp_output_51_0 = 1.0 - simplePerlin3D8;
	// World DOWN direction in object space (direction transform, w = 0).
	vec3 normalizeResult69 = normalize((inverse(MODEL_MATRIX) * vec4(0.0, -1.0, 0.0, 0.0)).xyz);
	vec3 temp_output_1_0_g1 = normalizeResult69 * 0.3;
	vec3 temp_output_2_0_g1 = normalizeResult69;
	vec3 temp_output_13_0_g1 = VERTEX - temp_output_1_0_g1;
	float dotResult12_g1 = dot(temp_output_13_0_g1, temp_output_2_0_g1);
	float dotResult11_g1 = dot(temp_output_2_0_g1, temp_output_2_0_g1);
	float temp_output_70_0 = clamp(dot(VERTEX - temp_output_1_0_g1, temp_output_2_0_g1), 0.0, 1.0);
	// Broil position vs the projection onto the down-axis line.
	vec3 broil = (NORMAL * (temp_output_51_0 - _Spikyness) * _BroilSize) + VERTEX;
	vec3 proj = (temp_output_13_0_g1 - ((temp_output_2_0_g1 * dotResult12_g1) / dotResult11_g1))
		+ temp_output_1_0_g1;
	vec3 lerpResult65 = mix(broil, proj, temp_output_70_0);
	local_vertex = VERTEX;   // o.ase_texcoord7 = v.vertex — PRE-displacement
	VERTEX = lerpResult65;   // ASE_ABSOLUTE_VERTEX_POS: replace
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Unity frag(), lines 590-648 + SurfaceData + UniversalFragmentPBR.
	float t = _TimeParameters.x;
	// Cloud noise on the post-displacement world position (Unity recomputes on
	// the tSpace world pos — faithful).
	vec4 appendResult16 = vec4(world_pos.x, world_pos.y + t, world_pos.z, 0.0);
	float simplePerlin3D8 = snoise(appendResult16.xyz * _CloudSize) * 0.5 + 0.5;
	float temp_output_51_0 = 1.0 - simplePerlin3D8;
	// Flatten weight recomputed on the packed pre-displacement vertex.
	vec3 normalizeResult69 = normalize((inverse(MODEL_MATRIX) * vec4(0.0, -1.0, 0.0, 0.0)).xyz);
	float temp_output_70_0 = clamp(dot(local_vertex - normalizeResult69 * 0.3, normalizeResult69), 0.0, 1.0);
	float lerpResult74 = mix(temp_output_51_0, 0.0, temp_output_70_0);
	float lerpResult60 = mix(gradient58_color(lerpResult74), gradient20_color(lerpResult74), _Wrath);

	// Lightning emission.
	float simplePerlin2D29 = snoise2D(vec2(t * 2.0, t * 2.0)) * 0.5 + 0.5;
	float originY = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
	// raw remap: (0.0 + (saturate(sin(t + originY) - _LightningInterval) - 0.0)
	//             * (1.0 - 0.0) / ((1.0 - _LightningInterval) - 0.0))
	float lightning = simplePerlin2D29
		* (clamp(sin(t + originY) - _LightningInterval, 0.0, 1.0) / (1.0 - _LightningInterval))
		* 0.5 * simplePerlin3D8 * simplePerlin3D8;
	float lerpResult61 = mix(0.0, lightning, _Wrath);

	ALBEDO = vec3(lerpResult60);
	EMISSION = vec3(lerpResult61);
	METALLIC = 0.0;
	ROUGHNESS = 1.0 - 0.0;   // Smoothness = 0 -> roughness inverse
	// Normal = (0,0,1) tangent == geometric normal — nothing written to NORMAL_MAP.
	// Occlusion = 1 (unwritten); Alpha = 1, no _ALPHATEST_ON clip.
}