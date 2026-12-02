// Port of Unity "KoboldKare/Foliage" (Assets/KoboldKare/Shaders/Foliage.shader) —
// alpha-cutout opaque foliage: base-color map with an alpha clip, world-space normal
// taken from the mesh's TEXCOORD2 channel, fully rough non-metal surface.
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// DepthNormals/Meta passes are pipeline plumbing Godot handles internally or ignores.
//
// Translation notes:
// - _ALPHATEST_ON is LIVE: Unity clip(Alpha - AlphaClipThreshold) -> Godot
//   ALPHA_SCISSOR_THRESHOLD (fragments whose ALPHA is below it get discarded — the
//   engine-idiomatic equivalent of clip()).
// - Blend One Zero (opaque replace) + ZWrite On + Queue Geometry are Godot defaults.
//   Unity's AlphaToMask On has no Godot 4 render-mode equivalent; the hard scissor
//   cutout is the functional match (MSAA coverage edges differ slightly).
// - Cull Off -> cull_disabled (foliage cards render from both sides).
// - Normal: Unity feeds Normal = mesh TEXCOORD2.xyz and, with _NORMAL_DROPOFF_WS
//   (lines 538-539: inputData.normalWS = Normal), uses it DIRECTLY as the WORLD
//   normal after NormalizeNormalPerPixel. Godot's UV2 builtin is vec2-only, so this
//   port approximates with vec3(UV2, 0.0) — exactly what Unity computes when
//   TEXCOORD2.zw = 0. OPEN QUESTION: Unity meshes can carry Vector3 UV channels; if
//   the foliage meshes store real normals in uv2, the glTF pipeline must carry them
//   (TEXCOORD_1 -> CUSTOM0 vertex attribute) for correct lighting — verify against
//   an actual foliage mesh before trusting the result. Zero-length normals fall back
//   to the geometric (vertex-interpolated) normal instead of producing NaN.
// - Smoothness = 0 -> ROUGHNESS = 1.0; Metallic = 0.0; Emission = 0 (unwritten);
//   Occlusion = 1 (unwritten). No _SPECULAR_SETUP define -> metallic workflow,
//   SPECULAR stays at its 0.5 default.
// - Engine-managed approximations: bakedGI / SH sampling / vertexLighting / fog /
//   shadow plumbing (see emissive_basic header for the full lit-template rationale).
//   ASE_FOG is defined; Godot applies its own environment fog to lit materials.
// - Vertex stage is passthrough (ASE_ABSOLUTE_VERTEX_POS is defined but the graph's
//   vertex slot is unconnected — v.vertex.xyz = itself, no displacement).
// - Dead Unity branches dropped: _TRANSMISSION_ASE/_TRANSLUCENCY_ASE/_REFRACTION_ASE/
//   ASE_FINAL_COLOR_ALPHA_MULTIPLY/_CLEARCOAT/_DBUFFER/ASE_DEPTH_WRITE_ON are not
//   defined by this shader's Properties/defines.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D _BaseColorMap : source_color;
// Brightness/color boost (vec4) multiplied into the albedo — Rose's dial for
// making the foliage pop; default keeps Unity parity (no boost).
uniform vec4 _ColorBoost = vec4(1.0, 1.0, 1.0, 1.0);
uniform float _AlphaClip = 0.5;   // Range(0, 1)
uniform vec4 _BaseColorMap_ST = vec4(1.0, 1.0, 0.0, 0.0);

void fragment() {
	// Unity frag(), lines 493-507 + clip (524-526) + SurfaceData assembly (591-601)
	// + UniversalFragmentPBR + return color.
	vec2 uv_BaseColorMap = UV * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
	vec4 tex2DNode8 = texture(_BaseColorMap, uv_BaseColorMap);

	ALBEDO = tex2DNode8.rgb * _ColorBoost.rgb + _ColorBoost.a * 0.0;   // Albedo x boost (rgb; a reserved)
	ALBEDO = clamp(ALBEDO, vec3(0.0), vec3(8.0));

	// Normal = TEXCOORD2.xyz as world normal (_NORMAL_DROPOFF_WS). Godot's NORMAL
	// builtin is view-space, so convert world -> view with VIEW_MATRIX (w=0: the
	// rotation part only, no translation).
	vec3 worldN = vec3(UV2, 0.0);
	if (length(worldN) > 0.00001) {
		NORMAL = normalize((VIEW_MATRIX * vec4(worldN, 0.0)).xyz);
	}

	METALLIC = 0.0;   // float Metallic = 0.0
	ROUGHNESS = 1.0;   // Smoothness = 0 -> roughness = 1 - smoothness

	// Unity clip(Alpha - _AlphaClip) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (tex2DNode8.a < _AlphaClip) {
		discard;
	}
}