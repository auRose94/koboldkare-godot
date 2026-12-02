// Port of Unity "Naelstrof/SplashMesh" (Assets/KoboldKare/Shaders/SplashMesh.shader)
// — the fluid splash mesh: a vertex morph (flatten <-> squash driven by
// _MeshProgress x uv.y) plus an unlit scrolling-noise cutout tinted by _Color.
//
// Scope: Forward pass only. ShadowCaster/DepthOnly passes are pipeline plumbing
// Godot handles internally — and Godot's shadow pass uses the displaced vertex
// too, matching Unity's ShadowCaster behavior.
//
// Translation notes:
// - VERTEX MORPH (live; ASE_ABSOLUTE_VERTEX_POS IS defined, so v.vertex.xyz =
//   value). The ASE graph reduces to:
//     flatten = (x, y, 0)                                  — vertex minus its z axis
//     squash  = lerp((0,0,z+0.5), (x,y,z), 0.5) = (x/2, y/2, z + 0.25)  — lerpResult25
//     vertex  = lerp(flatten, squash, (1 - _MeshProgress) * uv.y)       — lerpResult18
// - UNLIT: the Unity frag has NO PBR block — it ends in `return half4(Color,
//   Alpha)` (line 436). Under Godot that final color is the unshaded ALBEDO slot.
// - _ALPHATEST_ON is LIVE: clip(Alpha - 0.1) -> ALPHA_SCISSOR_THRESHOLD. The
//   0.1 is the shader's constant AlphaClipThreshold (the _AlphaCutoff property
//   is hidden boilerplate the graph never reads). Opaque-replace blending +
//   ZWrite On + Cull Back are Godot defaults; AlphaToMask Off is the default.
// - _TimeParameters.x is Unity's RAW time in seconds (UnityInput.hlsl:44), fed
//   verbatim by the URPGlobals autoload — NOT _Time.x, which is t/20.
// - Texture hints: Unity's noise maps default to sRGB import; if the assigned
//   assets are marked linear, drop the source_color hints (only the .r channel
//   is sampled, so the difference is small).
// - Dead Unity branches dropped: _DBUFFER / _ALPHAPREMULTIPLY_ON / LOD_FADE_CROSSFADE
//   / ASE_FOG are not defined by this shader; tessellation is never compiled.
shader_type spatial;
render_mode unshaded;

global uniform vec4 _TimeParameters;   // fed by the URPGlobals autoload

uniform sampler2D _TextureSample0 : source_color;
uniform vec4 _Color = vec4(0.4009434, 0.492623, 1.0, 0.0);
uniform float _MeshProgress = 0.0;   // Range(0, 1)
uniform float _MaskProgress = 0.0;   // Range(0, 1)
uniform sampler2D _Texture0 : source_color;

void vertex() {
	// Unity VertexFunction(), lines 249-260: the flatten <-> squash morph.
	vec3 flatten = vec3(VERTEX.x, VERTEX.y, 0.0);
	vec3 squash = vec3(VERTEX.x * 0.5, VERTEX.y * 0.5, VERTEX.z + 0.25);   // lerpResult25
	VERTEX = mix(flatten, squash, (1.0 - _MeshProgress) * UV.y);   // lerpResult18
}

void fragment() {
	// Unity frag(), lines 394-417 + `return half4(Color, Alpha)`.
	vec4 color55 = vec4(1.0, 1.0, 1.0, 0.0);   // constant in both gamma paths
	vec4 lerpResult56 = mix(_Color, color55, 0.5);
	vec2 texCoord33 = UV * vec2(4.0, 1.0) + vec2(0.0, 0.0);
	float mulTime37 = _TimeParameters.x * 0.6;
	vec2 appendResult43 = vec2(texCoord33.x + mulTime37, texCoord33.y);
	float mulTime35 = _TimeParameters.x * 0.4;
	vec2 appendResult44 = vec2(texCoord33.x, texCoord33.y + mulTime35);
	vec2 appendResult45 = vec2(
		texture(_Texture0, appendResult43).r,
		texture(_Texture0, appendResult44).r);
	vec2 texCoord10 = UV * vec2(4.0, 1.0) + vec2(0.0, 0.0);
	float temp_output_29_0 = clamp(
		texture(_TextureSample0, ((appendResult45 - vec2(0.5, 0.5)) * vec2(0.05, 0.05)) + texCoord10).r
			- _MaskProgress, 0.0, 1.0);
	vec4 lerpResult54 = mix(_Color, lerpResult56, temp_output_29_0);

	float smoothstepResult30 = smoothstep(0.1, 0.7, temp_output_29_0);

	vec3 Color = lerpResult54.rgb;
	float Alpha = smoothstepResult30;

	ALBEDO = Color;   // return half4(Color, Alpha) under unshaded
	// Unity clip(Alpha - 0.1) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (Alpha < 0.1) {
		discard;
	}
}