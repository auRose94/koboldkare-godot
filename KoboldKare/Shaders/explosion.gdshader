// Port of Unity "Explosion" (Assets/KoboldKare/Shaders/Explosion.shader) — the
// explosion fireball: animated 3D simplex noise over the LOCAL position
// (drifting up in z over time) samples a hardcoded white->gold->red->black
// Unity Gradient; at progression 0 the result is multiplied by an HDR-white
// constant (the flash) that fades out as _ExplosionProgression rises, and the
// alpha-clip threshold rises toward 1 so the fireball dissolves away.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly passes are pipeline plumbing
// Godot handles internally or ignores (Godot's shadow pass runs the same clip).
//
// LIVE branches: _ALPHATEST_ON with a DYNAMIC threshold:
//   clipThreshold = pow(abs((1 - _ExplosionProgression) + 1), -10)
//   (~0.000977 at progression 0 -> 1.0 at progression 1).
// DEAD branches dropped: _DBUFFER/_ALPHAPREMULTIPLY_ON/LOD_FADE_CROSSFADE not
// defined; ASE_FOG is not defined (no fog mix); no PBR block — Unity ends in
// `return half4(Color, Alpha)` -> unshaded ALBEDO slot.
//
// Translation notes:
// - Unity Gradient node 31 is HARDCODED: color keys (NewGradient float4s are
//   (r,g,b,TIME)): (1,1,1)@0, (0.9150943,0.7245994,0.09927912)@0.2439918,
//   (0.8509804,0.2162986,0.172549)@0.5258717, (0,0,0)@1; ALPHA keys (0,0) and
//   (1,1) -> alpha == the sampled t (linear 0->1). gradient_color() reproduces
//   Unity Gradient's piecewise-linear + clamped semantics.
// - Noise: ASE SimplePerlin3D — the SAME snoise function as fuse_dissolver
//   (extracted verbatim there; identical text here), sampled at
//   (local.x, local.y, local.z + t*0.25) + t*0.25 all scaled x2, remapped 0..1.
// - Flash term: temp_output_20_0 = 1 - pow(abs(progression + 1), -10)
//   (0 at progression 0 -> ~0.999 at 1); lerp(HDR*grad, grad, that).
//   color47 = (11.98431,...) gamma-space constant (the Unity graph's literal;
//   the linear-space 236.02 branch is unreachable in the port's pipeline
//   convention — both branches ARE the file's, gamma chosen per IsGammaSpace
//   parity with our other unlit ports).
// - Cull Off -> cull_disabled (the fireball is seen from inside too).
// - _TimeParameters.x is Unity's RAW seconds (UnityInput.hlsl:44, URPGlobals-fed).
// - Blend One Zero + ZWrite On are Godot defaults (opaque queue).
// - Vertex stage is passthrough; local position packed as a varying.
shader_type spatial;
render_mode unshaded, cull_disabled;

global uniform vec4 _TimeParameters;   // fed by the URPGlobals autoload

uniform float _ExplosionProgression = 0.0;   // Range(0, 1)

varying vec3 local_pos;   // Unity ase_texcoord3 = v.vertex

// ASE SimplePerlin3D (identical text to fuse_dissolver.gdshader, extracted
// verbatim from the Unity source; mod3D289 split _3/_4 for Godot's no-overload
// rule).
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

// Unity Gradient node 31 — piecewise-linear, clamped (Unity Sample semantics).
// Color keys: (1,1,1)@0, (0.9150943,0.7245994,0.09927912)@0.2439918,
// (0.8509804,0.2162986,0.172549)@0.5258717, (0,0,0)@1.
vec3 gradient_color(float t) {
	if (t <= 0.0) {
		return vec3(1.0, 1.0, 1.0);
	}
	if (t <= 0.2439918) {
		return mix(vec3(1.0, 1.0, 1.0), vec3(0.9150943, 0.7245994, 0.09927912),
			(t - 0.0) / (0.2439918 - 0.0));
	}
	if (t <= 0.5258717) {
		return mix(vec3(0.9150943, 0.7245994, 0.09927912), vec3(0.8509804, 0.2162986, 0.172549),
			(t - 0.2439918) / (0.5258717 - 0.2439918));
	}
	if (t <= 1.0) {
		return mix(vec3(0.8509804, 0.2162986, 0.172549), vec3(0.0, 0.0, 0.0),
			(t - 0.5258717) / (1.0 - 0.5258717));
	}
	return vec3(0.0, 0.0, 0.0);
}

void vertex() {
	local_pos = VERTEX;   // o.ase_texcoord3 = v.vertex — passthrough stage
}

void fragment() {
	// Unity frag(), lines 452-494 + clip (500-502) + `return half4(Color, Alpha)`.
	float t = _TimeParameters.x;
	vec4 color47 = vec4(11.98431, 11.98431, 11.98431, 1.0);   // gamma-space literal
	float mulTime27 = t * 0.25;
	vec3 break33 = local_pos;
	vec4 appendResult35 = vec4(break33.x, break33.y, break33.z + mulTime27, 0.0);
	float simplePerlin3D8 = snoise((appendResult35 + mulTime27).xyz * 2.0);
	simplePerlin3D8 = simplePerlin3D8 * 0.5 + 0.5;
	float temp_output_20_0 = (1.0 - pow(abs(_ExplosionProgression + 1.0), -10.0));
	vec3 grad = gradient_color(simplePerlin3D8);
	vec3 lerpResult50 = mix((color47.rgb * grad), grad, temp_output_20_0);

	vec3 Color = lerpResult50;
	float Alpha = simplePerlin3D8;   // Unity: SampleGradient(...).a — alpha keys (0,0),(1,1) make .a == t
	float AlphaClipThreshold = pow(abs((1.0 - _ExplosionProgression) + 1.0), -10.0);

	ALBEDO = Color;   // return half4(Color, Alpha) under unshaded
	// Unity clip(Alpha - AlphaClipThreshold) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (Alpha < AlphaClipThreshold) {
		discard;
	}
}