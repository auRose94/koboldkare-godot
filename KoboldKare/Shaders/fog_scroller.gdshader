// Port of Unity "FogScroller" (Assets/KoboldKare/Textures/Fog/FogScroller.shader) —
// additive scrolling fog plane: a time-panned fog texture gated by a mask texture.
//
// Scope: Forward pass only. DepthOnly / Universal2D are pipeline plumbing Godot
// handles internally or ignores.
//
// Translation notes:
// - Blend One One -> blend_add. Unity's factors are One/One (the returned Alpha=1
//   never scales the contribution), so Godot's additive mode matches either way.
// - ZWrite Off -> depth_draw_never; Cull Off -> cull_disabled; ZTest LEqual default.
// - Panner: Unity (_TimeParameters.x * _UVScroll + uv).xy == TIME * _UVScroll.xy + UV
//   (the float2 assignment truncates the vec4 expression to its xy pair).
// - _Mask_ST is Unity's texture tiling/offset, generated from the assigned texture's
//   import settings — no Godot equivalent, so it stays a uniform (default untiled).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform sampler2D _Mask : source_color;
uniform sampler2D _FogTexture : source_color;
uniform vec4 _UVScroll = vec4(0.0, -0.1, 0.0, 0.0);
uniform float _Intensity = 0.0;
uniform vec4 _Mask_ST = vec4(1.0, 1.0, 0.0, 0.0);

// ASE saturates scalars AND vectors — provide the full overload set.
float saturate(float x) { return clamp(x, 0.0, 1.0); }
vec2 saturate(vec2 x) { return clamp(x, vec2(0.0), vec2(1.0)); }
vec3 saturate(vec3 x) { return clamp(x, vec3(0.0), vec3(1.0)); }
vec4 saturate(vec4 x) { return clamp(x, vec4(0.0), vec4(1.0)); }

void fragment() {
	// Unity frag(), lines 378-384: panner12 = (_TimeParameters.x * _UVScroll + uv);
	// uv_Mask = uv * _Mask_ST.xy + _Mask_ST.zw;
	// Color = saturate(tex2D(_FogTexture, panner12).r * _Intensity * tex2D(_Mask, uv_Mask)).rgb
	vec2 panner12 = TIME * _UVScroll.xy + UV;
	vec2 uv_Mask = UV * _Mask_ST.xy + _Mask_ST.zw;
	float fogR = texture(_FogTexture, panner12).r;
	vec4 maskTex = texture(_Mask, uv_Mask);
	ALBEDO = saturate(fogR * _Intensity * maskTex).rgb;
	ALPHA = 1.0;   // float Alpha = 1
}
