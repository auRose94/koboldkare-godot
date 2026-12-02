// Port of Unity "ItemTeardrop" (Assets/KoboldKare/Shaders/ItemHighlighter.shader) —
// the floating teardrop marker shown over world items: sin-wobbles vertices along a
// camera-relative axis, alpha-fades in with distance and fades out on facing.
//
// Scope: Forward pass only. The other six passes are pipeline plumbing Godot handles
// internally or ignores:
//   DepthOnly / DepthNormals / DepthNormalsOnly — depth + normal prepasses (Godot renders its own)
//   Universal2D                                 — URP 2D-renderer path, unused at runtime here
//   SceneSelectionPass / ScenePickingPass       — editor gizmo/id passes, no runtime effect
//
// Translation notes:
// - Blend SrcAlpha OneMinusSrcAlpha + Queue Transparent -> write ALPHA; Godot routes
//   alpha-writing materials into its transparent pass with the same blend math.
// - ZWrite Off -> depth_draw_never (explicit; Godot's transparent pipeline also skips
//   depth writes by default). ZTest LEqual / Cull Back are defaults in both engines.
// - _ProjectionParams.y (Unity camera near clip) has no Godot builtin -> _NearClip uniform,
//   default 0.05 = the game's main-camera nearClipPlane (CameraConfigurationListener.cs).
//   Wire from Camera3D.near if a different camera renders this material.
// - Vertex wobble axis: Unity mul(GetWorldToObjectMatrix(), float4(cross(up, viewDir), 0))
//   -> inverse(MODEL_MATRIX) * vec4(dir, 0.0) (w=0 kills translation; linear part only).
// - ase_worldNormal: TransformObjectToWorldNormal(v.normal) == MODEL_NORMAL_MATRIX * NORMAL
//   — both are transpose(inverse(mat3(model-to-world))), i.e. the same matrix.
// - eyeDepth = -TransformWorldToView(TransformObjectToWorld(v.vertex)).z, computed BEFORE
//   the wobble displaces v.vertex (Unity's order preserved). Both engines' view space has
//   -Z forward, so negating z yields positive depth in front of the camera.
// - o.worldPos interpolant is POST-wobble TransformObjectToWorld(v.vertex) — same here.
// - Fragment recomputes ase_worldViewDir from interpolated WorldPosition (not a varying),
//   matching ASE_NEEDS_FRAG_WORLD_POSITION.
// - SafeNormalize comes from URP includes; this zero-length guard approximates it
//   (degenerate case only — camera-to-fragment direction is never exactly zero).
// - Dead Unity branches dropped: _ALPHATEST_ON/_DBUFFER/_ALPHAPREMULTIPLY_ON/
//   LOD_FADE_CROSSFADE/ASE_FOG keywords are not set by this shader's Properties.
shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform vec4 _BaseColor = vec4(1.0, 1.0, 1.0, 0.0);
uniform float _NearClip = 0.05;   // stands in for Unity's _ProjectionParams.y (camera near clip)

varying vec3 world_normal;
varying vec3 world_pos;
varying float eye_depth;

// ASE saturates scalars AND vectors — provide the full overload set.
float saturate(float x) { return clamp(x, 0.0, 1.0); }
vec2 saturate(vec2 x) { return clamp(x, vec2(0.0), vec2(1.0)); }
vec3 saturate(vec3 x) { return clamp(x, vec3(0.0), vec3(1.0)); }
vec4 saturate(vec4 x) { return clamp(x, vec4(0.0), vec4(1.0)); }

// URP SafeNormalize: normalize with a zero-length guard.
vec3 safe_normalize(vec3 v) {
	float len = length(v);
	if (len < 0.00001) return vec3(0.0);
	return v / len;
}

void vertex() {
	// Unity VertexFunction(), lines 241-275, in order.
	float mulTime26 = TIME * 2.0;   // _TimeParameters.x * 2.0
	vec3 ase_worldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 ase_worldViewDir = CAMERA_POSITION_WORLD - ase_worldPos;
	ase_worldViewDir = normalize(ase_worldViewDir);
	vec3 transform37 = (inverse(MODEL_MATRIX) * vec4(cross(vec3(0.0, 1.0, 0.0), ase_worldViewDir), 0.0)).xyz;

	float eyeDepth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;   // pre-wobble
	eye_depth = eyeDepth;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;

	// non-ABSOLUTE mode (ASE_ABSOLUTE_VERTEX_POS not defined): v.vertex.xyz += vertexValue
	vec3 vertexValue = sin(mulTime26 + UV.y) * transform37 * UV.y * 0.25;
	VERTEX += vertexValue;

	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;   // post-wobble, matches o.worldPos
}

void fragment() {
	float cameraDepthFade22 = ((eye_depth - _NearClip - 10.0) / 3.0);
	vec3 normalizedWorldNormal = normalize(world_normal);
	vec3 ase_worldViewDir = CAMERA_POSITION_WORLD - world_pos;
	ase_worldViewDir = safe_normalize(ase_worldViewDir);
	vec3 normalizeResult60 = normalize(ase_worldViewDir);
	float dotResult13 = dot(normalizedWorldNormal, normalizeResult60);

	// Unity: Color = _BaseColor.rgb; Alpha = saturate(cameraDepthFade22 * saturate((1 - uv.y) * dot)).
	ALBEDO = _BaseColor.rgb;
	ALPHA = saturate(cameraDepthFade22 * saturate((1.0 - UV.y) * dotResult13));
}
