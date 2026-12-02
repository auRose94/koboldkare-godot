// Port of Unity "NipplePumpShader" (Assets/KoboldKare/Shaders/NipplePumpShader.shader)
// — unlit matcap glass for the nipple pump: softbody-jiggle vertex displacement
// (verlet poses fed as _JiggleInfos, weighted by mesh vertex color), a scene-color
// grab distorted along the view-space normal (scaled by _Distortion x camera
// distance), and a matcap sampled with the view-space normal. Alpha = 1: the
// Transparent queue + SrcAlpha blend render as opaque-replace pixels.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly
// passes are pipeline plumbing Godot handles internally or ignores (its shadow
// pass displaces with the same _JiggleInfos data, matching Unity's ShadowCaster).
//
// Translation notes:
// - SOFTBODY DISPLACEMENT (live, ADDITIVE — ASE_ABSOLUTE_VERTEX_POS is not
//   defined): blend = saturate(COLOR.r + COLOR.g + COLOR.b); offset = sum over 8
//   _JiggleInfos pairs of (verlet.xyz - target.xyz) * (1 - smoothstep(0,
//   target.w, distance(vertex, target.xyz))) * verlet.w * blend. _JiggleInfos is
//   a material uniform array fed at runtime by the jiggle/softbody system (the
//   Wave-2 port feeds it here exactly like Unity's C# fed the property block).
// - ORDERING: Unity computes the grab screen-pos and the camera-distance scalar
//   from the PRE-displacement vertex. This port keeps the camera-distance
//   interpolator pre-displacement, but the grab uses Godot's SCREEN_UV, which is
//   the displaced rasterized pixel — a small, documented deviation (jiggle
//   offsets are sub-meter).
// - worldToCamera == VIEW_MATRIX here: both view spaces are right-handed Y-up
//   with matching x/y axes (only the z sign differs, and every use consumes .xy
//   only) — matcap uv = (viewNormal * 0.5 + 0.5).xy, distortion = viewNormal.xy
//   * (_Distortion * 1/distance(camera, vertex)).
// - UNLIT: the Unity frag ends in `return half4(Color, Alpha)` with no PBR block
//   -> unshaded ALBEDO slot. Color = grab * _GlassColor + matcap.
// - Grab: SHADERGRAPH_SAMPLE_SCENE_COLOR -> hint_screen_texture; sampling it
//   moves this material into Godot's transparent pipeline (grab ordering).
//   Unity's ZWrite Off -> depth_draw_never; Blend SrcAlpha OneMinusSrcAlpha at
//   Alpha = 1 == opaque replace (Godot default), Cull Back is default.
// - smoothstep(0, radius, dist) is verbatim: radius comes from data and Unity
//   has the same degenerate-edge behavior — no guard added.
// - Dead Unity plumbing dropped: ASE_FOG is not defined (no fog mix), the
//   worldPos interpolator is only used via the camera-distance scalar, and
//   tessellation is never compiled.
shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform float _Distortion = 0.5;
uniform sampler2D _Matcap : source_color;
uniform vec4 _GlassColor = vec4(0.0, 0.4788829, 0.7830189, 0.0);

// Softbody verlet poses, pairs of (target.xyz, radius) and (verlet.xyz, blend) —
// fed at runtime by the jiggle system (material array, like Unity's block).
uniform vec4 _JiggleInfos[16];

uniform sampler2D screen_texture : hint_screen_texture;

varying vec3 world_normal;
varying float vertex_to_frag;   // Unity vertexToFrag12 = 1/distance(camera, vertex)

void vertex() {
	// Unity VertexFunction(), lines 272-310.
	float blend3_g1 = clamp(COLOR.r + COLOR.g + COLOR.b, 0.0, 1.0);
	vec3 vertexPosition3_g1 = VERTEX;
	vec3 vertexOffset = vec3(0.0, 0.0, 0.0);
	for (int i = 0; i < 8; i++) {
		vec4 targetPosePositionRadius = _JiggleInfos[i * 2];
		vec4 verletPositionBlend = _JiggleInfos[i * 2 + 1];
		vec3 movement = verletPositionBlend.xyz - targetPosePositionRadius.xyz;
		float dist = distance(vertexPosition3_g1, targetPosePositionRadius.xyz);
		float multi = 1.0 - smoothstep(0.0, targetPosePositionRadius.w, dist);
		vertexOffset += movement * multi * verletPositionBlend.w * blend3_g1;
	}
	// Unity computes vertexToFrag12 BEFORE the displacement — keep that order.
	vec3 ase_worldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vertex_to_frag = 1.0 / distance(CAMERA_POSITION_WORLD, ase_worldPos);
	VERTEX += vertexOffset;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;   // TransformObjectToWorldNormal
}

void fragment() {
	// Unity frag(), lines 424-437 + `return half4(Color, Alpha)`.
	vec3 ase_worldNormal = world_normal;
	vec3 viewNormal = (VIEW_MATRIX * vec4(ase_worldNormal, 0.0)).xyz;
	vec2 distortionOffset = viewNormal.xy * (_Distortion * vertex_to_frag);
	vec4 fetchOpaqueVal15 = vec4(texture(screen_texture, SCREEN_UV + distortionOffset).rgb, 1.0);
	vec3 Color = ((fetchOpaqueVal15 * _GlassColor)
		+ texture(_Matcap, (viewNormal * 0.5 + 0.5).xy)).rgb;
	ALBEDO = Color;
	ALPHA = 1.0;   // float Alpha = 1
}