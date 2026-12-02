// Port of Unity "EnergyBarDisplay" (Assets/KoboldKare/Shaders/EnergyBarDisplay.shader)
// — unlit segmented energy bar: the mesh's LOCAL X (shifted by +0.5, scaled by
// _MaxValue) indexes repeating bar segments; a segment is visible when
// _Value > its index, shaped by a hardcoded Unity Gradient's ALPHA ramp (the
// steep-on/rounded-off ends), tinted by _Color, clipped at 0.5.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly passes are pipeline plumbing
// Godot handles internally or ignores.
//
// LIVE branches: _ALPHATEST_ON (clip(Alpha - 0.5) -> ALPHA_SCISSOR_THRESHOLD).
// DEAD branches dropped: _DBUFFER/_ALPHAPREMULTIPLY_ON/LOD_FADE_CROSSFADE are
// not defined; ASE_FOG is not defined (no fog mix); no PBR block at all —
// Unity ends in `return half4(Color, Alpha)` -> unshaded ALBEDO slot.
//
// Translation notes:
// - The Unity Gradient node is HARDCODED: color keys (1,1,1)@0 and (1,1,1)@1
//   (color unused — only .a is sampled); ALPHA keys (0 @ t=0.04077211), (1 @
//   t=0.05282673), (1 @ t=0.9471732), (0 @ t=0.9638514). NewGradient's float2
//   pairs are (alpha, time); SampleGradient interpolates linearly and CLAMPS
//   outside the key range — gradient_alpha() below reproduces exactly that.
// - Segment index: (localX + 0.5) * _MaxValue; visible = saturate(sign(_Value -
//   index)) — sign() is 0/1 (values == index are NOT visible, matching sign()).
//   Local X comes from a varying (Unity packs v.vertex into the interpolator).
// - Alpha = _Color.a * gradientAlpha * segmentVisible; clip 0.5.
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Vertex stage is passthrough (no displacement, no ABSOLUTE define).
shader_type spatial;
render_mode unshaded;

uniform vec4 _Color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float _MaxValue = 5.0;   // Range(1, 10)
uniform float _Value = 0.0;      // Range(0, 10)

varying vec3 local_pos;   // Unity ase_texcoord3 = v.vertex

// Unity Gradient node 12 — ALPHA ramp only (hardcoded; color keys are white and
// only .a is sampled). Linear interpolation, clamped outside the key range
// (Unity Gradient.Sample semantics).
float gradient_alpha(float t) {
	// keys: (0, 0.04077211), (1, 0.05282673), (1, 0.9471732), (0, 0.9638514)
	if (t <= 0.04077211) {
		return 0.0;
	}
	if (t <= 0.05282673) {
		return (t - 0.04077211) / (0.05282673 - 0.04077211);
	}
	if (t <= 0.9471732) {
		return 1.0;
	}
	if (t <= 0.9638514) {
		return 1.0 - (t - 0.9471732) / (0.9638514 - 0.9471732);
	}
	return 0.0;
}

void vertex() {
	local_pos = VERTEX;   // o.ase_texcoord3 = v.vertex — passthrough stage
}

void fragment() {
	// Unity frag(), lines 401-421 + clip (428-430) + `return half4(Color, Alpha)`.
	float temp_output_11_0 = ((local_pos.x + 0.5) * _MaxValue);
	float lerpResult16 = mix(0.0, gradient_alpha(fract(temp_output_11_0)),
		clamp(sign(_Value - temp_output_11_0), 0.0, 1.0));

	vec3 Color = _Color.rgb;
	float Alpha = (_Color.a * clamp(lerpResult16, 0.0, 1.0));

	ALBEDO = Color;   // return half4(Color, Alpha) under unshaded
	// Unity clip(Alpha - 0.5) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (Alpha < 0.5) {
		discard;
	}
}