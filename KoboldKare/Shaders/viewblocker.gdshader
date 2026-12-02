// Port of Unity "Unlit/ViewBlocker" (Assets/KoboldKare/Shaders/ViewBlocker.shader).
// Solid-black blocker: draws over everything its geometry covers, regardless of depth.
//
// Translation notes:
// - Cull front    -> cull_front (identical semantics in both engines)
// - ZTest always  -> depth_test_disabled (Godot skips the depth test entirely,
//                    matching Unity's Always comparison — validated by
//                    tools/test_shaders.sh, which compiles this headless)
// - Queue Geometry+3 is render ORDER, not shader code: set material
//   render_priority above default geometry when instancing this.
// - frag returns float4(0,0,0,1) -> ALBEDO black + opaque alpha under unshaded.
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 1.0;   // frag returns float4(0,0,0,1)
}
