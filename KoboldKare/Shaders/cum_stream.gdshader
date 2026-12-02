// Port of Unity "CumStream" (Assets/KoboldKare/Shaders/CumStream.shader) —
// fully procedural liquid stream on a flat card: a sine "thickness" wave along
// uv.x fakes a cylindrical cross-section (analytic tube normal from sin/cos of
// the across-angle), the silhouette clips against that thickness, and a
// camera-relative matcap UV (view-dir x camera-up) samples _Texture0 as a glow
// added to _Color * 0.1. Opaque metallic surface (Metallic 0.3, Smoothness 1).
//
// Scope: Forward pass only (LightMode UniversalForward). ShadowCaster/DepthOnly/
// Meta passes are pipeline plumbing Godot handles internally or ignores.
//
// LIVE branches: _ALPHATEST_ON with AlphaClipThreshold = 0.0 (clip(visible - 0)
// — the stream silhouette; Godot ALPHA_SCISSOR_THRESHOLD = 0.0 discards strictly
// below zero, so == 0 survives exactly like clip()), _EMISSION (glow + matcap),
// _NORMALMAP + _NORMAL_DROPOFF_TS (the fake tube normal, tangent space),
// ASE_FOG (Godot applies its own environment fog).
// DEAD branches dropped: no _SPECULAR_SETUP (metallic workflow, Specular dead),
// transmission/translucency/refraction/clearcoat/dbuffer, LOD_FADE_CROSSFADE.
//
// Translation notes:
// - The wave/thickness block (Unity frag lines 505-520) is verbatim — all
//   constants folded OUT of nothing (thickRange 0.3, thickWaveSpd 7.5 are
//   shader literals, not properties). visible10 is the signed distance to the
//   stream edge; normal10 is the fake cylinder normal (not unit length —
//   Unity normalizes per-pixel for lighting only; the matcap dots use the raw
//   value, kept un-normalized here too).
// - Matcap UV (the g1/g2 helper chain, lines 522-536): viewDir = normalize(
//   camera - pos); cameraUpWorld = normalize(UNITY_MATRIX_I_V * up) -> Godot
//   (INV_VIEW_MATRIX * vec4(0,1,0,0)).xyz; right = normalize(cross(viewDir,
//   up)); uv = (dot(right, worldNormal), dot(cross(right, viewDir),
//   worldNormal)) * 0.5 + 0.5 -> texture(_Texture0).
// - Tangent-to-world: Unity builds tanToWorld rows from WORLD T/B/N. Godot's
//   fragment TANGENT/BINORMAL/NORMAL are view-space, so the port transforms the
//   composed view-space TBN*normal to world with mat3(INV_VIEW_MATRIX) — the
//   rotation inverse cancels the view rotation, giving the same world normal.
// - Vertex stage is passthrough (vertexValue = 0); uv0 and world position
//   carried via builtins/varying.
// - Blend One Zero + ZWrite On + Cull Back + opaque queue are Godot defaults.
// - Smoothness = 1.0 -> ROUGHNESS = 0.0; Occlusion = 1 (unwritten).
// - Engine-managed approximations: bakedGI / SH / vertexLighting / fog / shadow
//   plumbing (see emissive_basic header for the lit-template rationale).
shader_type spatial;

uniform vec4 _Color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D _Texture0 : source_color;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;   // passthrough + world pos
}

void fragment() {
	// Unity frag(), lines 505-547 + clip (563-565) + SurfaceData + UniversalFragmentPBR.
	vec2 texCoord11 = UV * vec2(1.0, 1.0) + vec2(0.0, 0.0);
	vec2 uv10 = texCoord11;
	float thickRange10 = 0.3;
	float thickWaveSpd10 = 7.5;
	float visible10 = 0.0;
	vec3 normal10 = vec3(0.0, 0.0, 0.0);
	float thickWave = uv10.x * thickWaveSpd10;
	float curThick = 1.0 - (sin(thickWave) * 0.5 + 0.5) * thickRange10;
	visible10 = curThick - (abs(uv10.y - 0.5) * 2.0);
	float acrossAng = ((((1.0 - uv10.y) - 0.5) / curThick) + 0.5) * 3.14159;
	float xWaveCos = cos(thickWave) * thickRange10;
	float xWaveSin = ((sin(thickWave) * 0.5) + 0.5) * thickRange10 + (1.0 - thickRange10);
	normal10 = vec3(
		xWaveCos,
		xWaveSin * cos(acrossAng),
		xWaveSin * sin(acrossAng));

	// Matcap UV helper chain (camera-relative basis around the view direction).
	vec3 normalizeResult7_g1 = normalize((CAMERA_POSITION_WORLD - world_pos));
	vec3 normalizeResult27_g2 = normalize(normalizeResult7_g1);
	vec3 viewToWorldDir6_g1 = normalize((INV_VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);   // camera up, world space
	vec3 normalizeResult31_g2 = normalize(viewToWorldDir6_g1);
	vec3 normalizeResult29_g2 = normalize(cross(normalizeResult27_g2, normalizeResult31_g2));
	// Tangent-to-world: Godot's fragment T/B/N are view-space; compose and rotate.
	vec3 viewTbnNormal = TANGENT * normal10.x + BINORMAL * normal10.y + NORMAL * normal10.z;
	vec3 worldNormal8_g1 = mat3(INV_VIEW_MATRIX) * viewTbnNormal;
	float dotResult10_g1 = dot(normalizeResult29_g2, worldNormal8_g1);
	float dotResult11_g1 = dot(cross(normalizeResult29_g2, normalizeResult27_g2), worldNormal8_g1);
	vec2 appendResult12_g1 = vec2(dotResult10_g1, dotResult11_g1);

	ALBEDO = _Color.rgb;   // float3 Albedo
	NORMAL_MAP = normal10 * 0.5 + 0.5;   // fake tube normal, tangent space -> engine TBN
	EMISSION = ((_Color * 0.1)
		+ texture(_Texture0, ((appendResult12_g1 * vec2(0.5, 0.5)) + vec2(0.5, 0.5)))).rgb;   // tex2Dlod base level
	METALLIC = 0.3;   // float Metallic
	ROUGHNESS = 1.0 - 1.0;   // Smoothness = 1.0 -> roughness inverse
	// Occlusion = 1 (unwritten); SPECULAR stays at default (no _SPECULAR_SETUP).
	// Unity clip(Alpha - 0.0) under OPAQUE blending: writing ALPHA
	// would force Godot's transparent pipeline (sorted draws, no depth
	// prepass), so the cutout is expressed with an explicit discard.
	if (visible10 < 0.0) {
		discard;
	}
}