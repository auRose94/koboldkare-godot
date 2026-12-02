// Port of Unity "CloudPuff" (Assets/KoboldKare/Clouds/CloudPuff.shader) — additive
// cloud puff shaded by a two-lobe Henyey-Greenstein phase blend: forward scattering
// toward the main light plus back scattering, gated by how face-on the fragment is.
//
// Scope: Forward pass only (LightMode UniversalForward). DepthOnly is pipeline
// plumbing Godot handles internally. The tessellation block (TESSELLATION_ON) is
// never compiled by this shader — no pragma enables it — so the plain vert path is
// all that runs; dropped along with the ASE tess-function dump.
//
// Translation notes:
// - Blend One One -> blend_add. Unity's factors are One/One (the returned Alpha=1
//   never scales the contribution), so Godot's additive mode matches either way.
//   (The pass also declares an alpha-side state "One OneMinusSrcAlpha"; with a
//   constant Alpha=1 its dst factor is zero, so it has no visible effect.)
// - ZWrite Off -> depth_draw_never; ZTest LEqual default. Cull Back is Godot's
//   default too — no cull mode written.
// - _MainLightPosition is URP's global main-light constant, now provided as a
//   Godot GLOBAL shader uniform by the URPGlobals autoload (KoboldKare/Scripts/
//   URPGlobals.gd) — no per-material wiring needed. Semantics (URP source:
//   UniversalRenderPipelineCore.cs:476/820 InitializeLightConstants_Common):
//   directional light -> xyz = unit vector pointing TOWARD the light, w = 0
//   (Godot: DirectionalLight3D emits along -Z, so the autoload feeds +basis.z);
//   punctual light -> xyz = light position, w = 1; no main light ->
//   k_DefaultLightPosition (0,0,1,0).
// - The two-lobe HG phase uses d = dot(toEye, lerpResult69): with a directional
//   sun (w=0) that is dot(view-to-camera, view-to-light). Verbatim translation —
//   the ASE graph's paren grouping is preserved exactly (see line 379 comment).
// - Dead Unity branches dropped: _ALPHATEST_ON / LOD_FADE_CROSSFADE / ASE_FOG /
//   shadow-coordinate plumbing (ASE_NEEDS_FRAG_SHADOWCOORDS is not defined and
//   REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR needs ASE_SRP_VERSION <= 70108;
//   this export is 100501).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

uniform float _BackScattering = 0.811;      // Range(0, 1)
uniform vec4 _CloudColor = vec4(1.0, 1.0, 1.0, 1.0);
uniform float _ForwardScattering = 0.811;   // Range(0, 1)
uniform float _Brightness = 1.0;            // Range(-4, 4)
uniform float _PhaseFactor = 1.0;           // Range(-4, 4)

// URP's main-light global — fed every frame by the URPGlobals autoload.
global uniform vec4 _MainLightPosition;

varying vec3 world_normal;
varying vec3 world_pos;

// ASE saturates scalars AND vectors — provide the full overload set.
float saturate(float x) { return clamp(x, 0.0, 1.0); }
vec2 saturate(vec2 x) { return clamp(x, vec2(0.0), vec2(1.0)); }
vec3 saturate(vec3 x) { return clamp(x, vec3(0.0), vec3(1.0)); }
vec4 saturate(vec4 x) { return clamp(x, vec4(0.0), vec4(1.0)); }

void vertex() {
	// Unity VertexFunction(): passthrough (vertexValue is 0 in non-ABSOLUTE mode),
	// world-normal interpolant, and the ASE_NEEDS_FRAG_WORLD_POSITION positionWS.
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;   // TransformObjectToWorldNormal(v.ase_normal)
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;   // o.worldPos = positionWS
}

void fragment() {
	// Unity frag(), lines 364-380.
	float temp_output_2_0_g2 = _ForwardScattering;
	float temp_output_3_0_g2 = (temp_output_2_0_g2 * temp_output_2_0_g2);
	vec3 ase_worldViewDir = CAMERA_POSITION_WORLD - world_pos;   // (_WorldSpaceCameraPos.xyz - WorldPosition)
	ase_worldViewDir = normalize(ase_worldViewDir);
	vec3 lerpResult69 = mix(_MainLightPosition.xyz, (CAMERA_POSITION_WORLD - _MainLightPosition.xyz), _MainLightPosition.w);
	float dotResult14 = dot(ase_worldViewDir, lerpResult69);
	float temp_output_1_0_g1 = dotResult14;
	float temp_output_2_0_g3 = -_BackScattering;
	float temp_output_3_0_g3 = (temp_output_2_0_g3 * temp_output_2_0_g3);
	vec3 ase_worldNormal = world_normal;   // IN.ase_texcoord3.xyz
	float dotResult20 = dot(ase_worldViewDir, ase_worldNormal);
	float temp_output_22_0 = saturate(dotResult20);

	// Unity line 379 verbatim — paren grouping preserved exactly:
	// Color = (_CloudColor * ((_Brightness + ((A * (1.0 - 0.5)) + (B * 0.5)) * _PhaseFactor)) * facing²).rgb
	// where A/B are the two HG lobes (1-g²)/(4π·(g²+1-2gd)^1.5) with g=_ForwardScattering
	// and g=-_BackScattering, d=dotResult14.
	vec3 Color = ( _CloudColor * ( ( _Brightness + ( ( ( ( ( 1.0 - temp_output_3_0_g2 ) / ( ( 4.0 * PI ) * pow( ( ( temp_output_3_0_g2 + 1.0 ) - ( temp_output_2_0_g2 * 2.0 * temp_output_1_0_g1 ) ) , 1.5 ) ) ) * ( 1.0 - 0.5 ) ) + ( ( ( 1.0 - temp_output_3_0_g3 ) / ( ( 4.0 * PI ) * pow( ( ( temp_output_3_0_g3 + 1.0 ) - ( temp_output_2_0_g3 * 2.0 * temp_output_1_0_g1 ) ) , 1.5 ) ) ) * 0.5 ) ) * _PhaseFactor ) ) * ( temp_output_22_0 * temp_output_22_0 ) ) ).rgb;
	ALBEDO = Color;
	ALPHA = 1.0;   // float Alpha = 1
}
