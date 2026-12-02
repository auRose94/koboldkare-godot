shader_type spatial;
// ---------------------------------------------------------------------------
// JiggleSkin softbody — GPU path (GPU path TODO — CPU fallback active)
// ---------------------------------------------------------------------------
// Faithful port of Unity's JigglePhysicsSoftbodyShaderGraph.hlsl
// (KoboldKare/Packages/com.naelstrof.jigglephysics/Shaders/). The original is
// an Amplify ShaderEditor custom-expression vertex function that offsets each
// vertex by the summed influence of up to 8 jiggle zones:
//
//     for (i = 0; i < 8; i++) {
//         targetPosePositionRadius = _JiggleInfos[i*2];     // (root.x,y,z, radius)
//         verletPositionBlend      = _JiggleInfos[i*2 + 1]; // (solve.x,y,z, blend)
//         movement = verletPositionBlend.xyz - targetPosePositionRadius.xyz;
//         dist     = distance(vertexPosition, targetPosePositionRadius.xyz);
//         multi    = 1 - smoothstep(0, targetPosePositionRadius.w, dist);
//         vertexOffset += movement * multi * verletPositionBlend.w * blend;
//     }
//
// The CPU Verlet sim (JiggleRigBuilder.gd / JiggleSkin.gd) produces exactly the
// packed Vector4 array this shader consumes — see JiggleSkin.gd
// `_pack_jiggle_infos()` (mirrors JiggleSkin.cs UpdateMesh).
//
// VERTEX_POSITION is the local-space vertex position (Unity VERTEX == glsl
// VERTEX). The shader is inert unless a JiggleSkin assigns this shader to a
// target material AND packs _JIGGLE_INFOS; otherwise it is a no-op pass-through.
render_mode unshaded, vertex_lighting;

// 8 zones * 2 Vector4 (targetPosePositionRadius, verletPositionBlend).
// Size 16 matches the C# JiggleSkin.packedVectors (padded to 16).
uniform vec4 _JIGGLE_INFOS[16];
uniform float _JIGGLE_BLEND : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	vec3 vertex_offset = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec4 target_pose_position_radius = _JIGGLE_INFOS[i * 2];
		vec4 verlet_position_blend       = _JIGGLE_INFOS[i * 2 + 1];
		vec3 movement = verlet_position_blend.xyz - target_pose_position_radius.xyz;
		float dist = distance(VERTEX, target_pose_position_radius.xyz);
		float multi = 1.0 - smoothstep(0.0, target_pose_position_radius.w, dist);
		vertex_offset += movement * multi * verlet_position_blend.w * _JIGGLE_BLEND;
	}
	VERTEX += vertex_offset;
}
