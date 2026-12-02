shader_type spatial;
// PenetrationTech deformation reference fixture — NOT a production shader.
//
// Purpose: permanent compile-coverage member of the shader gate for
// penetration_deform.gdshaderinc (the port of Unity's
// Packages/com.naelstrof.penetrationtech/Shaders/Penetration.cginc). It
// exercises the penetrable-side entry point exactly the way the Unity
// avatar skin shader Assets/KoboldKare/Shaders/Kobold.shader does in its
// vertex stage:
//
//   worldPos = mul(GetObjectToWorldMatrix(), float4(v.vertex.xyz, 1)).xyz
//   GetDeformationFromPenetrators_float(worldPos, float4(v.texcoord2),
//                                       _CompressibleDistance, _Smoothness,
//                                       out deformedPos)
//   deformedLocal = mul(GetWorldToObjectMatrix(), float4(deformedPos, 1)).xyz
//   vertex = lerp(v.vertex.xyz, deformedLocal, v.ase_color.g)
//
// Kobold additionally gates the deformed result behind the Unity material
// keyword _PENETRATION_DEFORMATION_ON (toggled by ProceduralDeformation.cs);
// this fixture always exercises the call so the include cannot rot silently.
// All PenetrationTech uniforms are zero/unset here (blend == 0), so the
// deformation is inert at runtime — this shader compiles and renders plain
// gray, it does not visualize penetration data.

#include "penetration_deform.gdshaderinc"

// Kobold.shader material properties passed through to the entry point
// (they live on the consumer, not in the cginc include).
uniform float _CompressibleDistance = 0.5;
uniform float _Smoothness = 0.5;

void vertex() {
	// Kobold: mul(GetObjectToWorldMatrix(), float4(v.vertex.xyz, 1.0)).xyz
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Kobold: v.texcoord2 as float4. Godot meshes carry UV2 as vec2; the holeT
	// values (one component per penetrator slot) are baked into this channel by
	// ProceduralDeformation's editor bake on the Unity side.
	vec4 uv2 = vec4(UV2, 0.0, 0.0);
	vec3 deformed_position = world_position;
	GetDeformationFromPenetrators_float(world_position, uv2, _CompressibleDistance, _Smoothness, deformed_position);
	// Kobold: mul(GetWorldToObjectMatrix(), float4(deformedPos, 1.0)).xyz
	vec3 deformed_local = (inverse(MODEL_MATRIX) * vec4(deformed_position, 1.0)).xyz;
	// Kobold: lerp(v.vertex.xyz, deformedLocal, v.ase_color.g)
	VERTEX = mix(VERTEX, deformed_local, COLOR.g);
}

void fragment() {
	ALBEDO = vec3(0.8);
}
