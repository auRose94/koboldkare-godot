extends SceneTree
## Headless gate for the URPGlobals autoload (URP-style global shader uniforms).
## Verifies the pure math helpers + registration idempotency without a renderer.
## The shader-side value flow is covered by urp_globals_render_test.gd (opt-in,
## needs Xvfb + a GL driver — see tools/test_urp_globals_render.sh).
##
## Tree-dependent checks (global_transform on lights) run from _process, not
## _init: during SceneTree._init the tree is not yet live and nodes report
## !is_inside_tree() even after add_child.

const URP = preload("res://KoboldKare/Scripts/URPGlobals.gd")

var failures := 0
var ran := false

func check(label: String, got: Vector4, want: Vector4) -> void:
	var ok := absf(got.x - want.x) < 0.0001 and absf(got.y - want.y) < 0.0001 \
		and absf(got.z - want.z) < 0.0001 and absf(got.w - want.w) < 0.0001
	print(("  ok  " if ok else "  FAIL") + " " + label + " got=" + str(got) + " want=" + str(want))
	if not ok:
		failures += 1

func _init() -> void:
	print("URPGLOBALS headless gate")

	# 1. Registration is idempotent — call it twice (the autoload may already
	# have registered at startup when autoloads load in --script mode).
	URP.register_global_parameters()
	URP.register_global_parameters()
	var counts := {}
	for name in RenderingServer.global_shader_parameter_get_list():
		counts[str(name)] = counts.get(str(name), 0) + 1
	var names := ["_MainLightPosition", "_WorldSpaceLightPos0", "_WorldSpaceCameraPos",
		"_ProjectionParams", "_ScreenParams", "_Time", "_TimeParameters",
		"_SinTime", "_CosTime"]
	for name in names:
		var c: int = counts.get(name, 0)
		print(("  ok  " if c == 1 else "  FAIL") + " registered once: " + name + " count=" + str(c))
		if c != 1:
			failures += 1

func _process(_d) -> bool:
	if ran:
		return true
	ran = true

	# 2. Main-light position semantics (URP InitializeLightConstants_Common).
	# Lights must be inside the tree for global_transform to resolve (the
	# autoload only ever sees in-tree lights via find_children / get_node_or_null).
	check("default (no light)", URP.main_light_position(null), Vector4(0, 0, 1, 0))
	var dl := DirectionalLight3D.new()
	# basis.z = +X  (Godot emits along -Z, so this light travels toward -X)
	dl.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3.ZERO)
	get_root().add_child(dl)
	check("directional basis.z=+X", URP.main_light_position(dl), Vector4(1, 0, 0, 0))
	dl.free()
	var omni := OmniLight3D.new()
	omni.position = Vector3(5, 6, 7)
	get_root().add_child(omni)
	check("punctual at (5,6,7)", URP.main_light_position(omni), Vector4(5, 6, 7, 1))
	omni.free()

	# 3. Time layouts — at t=PI every component differs, so a wrong layout
	# (e.g. _TimeParameters.x as t/20, the 4.7.2 bug this gate once hid) fails.
	var pi := PI
	check("time_params(PI)", URP.time_params(pi), Vector4(pi / 20.0, pi, pi * 2.0, pi * 3.0))
	check("time_parameters(PI)", URP.time_parameters(pi), Vector4(pi, 0.0, -1.0, 0.0))
	check("sin_time_params(PI)", URP.sin_time_params(pi),
		Vector4(sin(pi / 8.0), sin(pi / 4.0), sin(pi / 2.0), sin(pi)))
	check("cos_time_params(PI)", URP.cos_time_params(pi),
		Vector4(cos(pi / 8.0), cos(pi / 4.0), cos(pi / 2.0), cos(pi)))

	# 4. Camera/screen params.
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 100.0
	check("projection_params", URP.projection_params(cam), Vector4(1, 0.05, 100, 0.01))
	cam.free()
	check("screen_params(1024,576)", URP.screen_params(Vector2i(1024, 576)),
		Vector4(1024, 576, 1.0 + 1.0 / 1024.0, 1.0 + 1.0 / 576.0))

	if failures == 0:
		print("URPGLOBALS GATE PASS")
		quit(0)
	else:
		print("URPGLOBALS GATE FAIL: " + str(failures) + " failures")
		quit(1)
	return true