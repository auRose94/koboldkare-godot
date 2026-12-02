// Port of Unity "SpaceBeam" (Assets/KoboldKare/Shaders/SpaceBeam.shader) — additive
// beam: a horizontally-scrolling texture tinted by a color that flashes between
// _BeamColor and _FlashColor whenever sin(TIME) exceeds 0.9.
//
// Scope: Forward pass only (LightMode UniversalForwardOnly). DepthOnly / Universal2D
// are pipeline plumbing Godot handles internally or ignores.
//
// Translation notes:
// - Blend One One -> blend_add. Unity's factors are One/One (the returned Alpha=1
//   never scales the contribution), so Godot's additive mode matches either way.
// - ZWrite Off -> depth_draw_never; Cull Off -> cull_disabled; ZTest LEqual default.
// - Flash weight: Unity remap (saturate(sin(t) - 0.9) - 0) * (1-0)/(0.1-0) — NOT
//   clamped afterwards, so mix() extrapolates past _FlashColor exactly like lerp().
// - texCoord12 is an identity UV transform (uv * (1,1) + (0,0)) — dropped.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform sampler2D _TextureSample0 : source_color;
uniform vec4 _BeamColor = vec4(1.0, 0.9435953, 0.5990566, 1.0);
uniform vec4 _FlashColor = vec4(1.0, 0.9435953, 0.5990566, 1.0);
uniform float _Visibility = 0.0;

// ASE saturates scalars AND vectors — provide the full overload set.
float saturate(float x) { return clamp(x, 0.0, 1.0); }
vec2 saturate(vec2 x) { return clamp(x, vec2(0.0), vec2(1.0)); }
vec3 saturate(vec3 x) { return clamp(x, vec3(0.0), vec3(1.0)); }
vec4 saturate(vec4 x) { return clamp(x, vec4(0.0), vec4(1.0)); }

void fragment() {
	// Unity frag(), lines 377-384.
	float flashWeight27 = saturate(sin(TIME) - 0.9) / 0.1;   // remap node output
	vec4 lerpResult27 = mix(_BeamColor, _FlashColor, flashWeight27);
	float mulTime11 = TIME * 0.5;
	vec4 beamTex = texture(_TextureSample0, UV + mulTime11 * vec2(1.0, 0.0));
	ALBEDO = (lerpResult27 * beamTex * _Visibility).rgb;
	ALPHA = 1.0;   // float Alpha = 1
}
