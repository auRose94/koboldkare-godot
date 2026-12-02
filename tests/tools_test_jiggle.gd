extends Node

## One-shot smoke test for the jiggle addon simulation core
## (JiggleRigBuilder.gd + handlers). Run as a scene:
##   godot --headless --path . res://tests/tools_test_jiggle.tscn
##
## Builds three 3-bone rigs over dummy Node3D bones and steps 90 physics
## frames (~1.5 s at 60 Hz; the first 0.2 s is SETTLE_TIME):
##   A) default JiggleSettings      -> gravity sag, length kept, root pinned
##   B) angle_elasticity = 1.0      -> confined to the target line
##   C) default + radius + sphere   -> depenetration holds the tip off a collider

const RUN_FRAMES := 90
const BONE_LENGTH := 0.5
const TELEPORT_FRAME := 45
const TELEPORT_OFFSET := Vector3(5.0, 0.0, 0.0)

var frame := 0
var failures: Array[String] = []

var anchor_a: Node3D
var anchor_b: Node3D
var anchor_c: Node3D
var builder_a: JiggleRigBuilder
var builder_b: JiggleRigBuilder
var builder_c: JiggleRigBuilder
var bones_a: Array[Node3D] = []
var bones_b: Array[Node3D] = []
var bones_c: Array[Node3D] = []
var rest_a: Array[Vector3] = []
var rest_b: Array[Vector3] = []
var rest_c: Array[Vector3] = []

func _ready() -> void:
	_build_rigs()
	print("physics fps = ", Engine.physics_ticks_per_second,
		", gravity = ", JiggleDefaults.get_default_gravity())

func _physics_process(_delta: float) -> void:
	frame += 1
	if frame == TELEPORT_FRAME:
		# Physically-accurate teleport mid-run (JiggleRigBuilder.cs:485-495).
		builder_a.prepare_teleport()
		anchor_a.global_position += TELEPORT_OFFSET
		builder_a.finish_teleport()
	if frame < RUN_FRAMES:
		return
	set_physics_process(false)
	_evaluate()
	for failure in failures:
		printerr("FAIL: ", failure)
	if failures.is_empty():
		print("PASS")
		get_tree().quit(0)
	else:
		print("FAIL (", failures.size(), " failures)")
		get_tree().quit(1)

func _build_rigs() -> void:
	# Rig A: horizontal chain along +X at height 2, default settings.
	var settings_a := _default_settings()
	anchor_a = _make_chain(bones_a, Vector3(0.0, 2.0, 0.0), Vector3(BONE_LENGTH, 0.0, 0.0))
	builder_a = _make_builder(bones_a, settings_a, [])
	rest_a = _positions(bones_a)

	# Rig B: identical geometry, maximal angle confinement.
	var settings_b := _default_settings()
	settings_b.angle_elasticity = 1.0
	anchor_b = _make_chain(bones_b, Vector3(0.0, 2.0, 0.0), Vector3(BONE_LENGTH, 0.0, 0.0))
	builder_b = _make_builder(bones_b, settings_b, [])
	rest_b = _positions(bones_b)

	# Rig C: vertical chain pointing down at a sphere collider.
	var settings_c := _default_settings()
	settings_c.radius_multiplier = 0.1
	# Flat radius curve: the DEFAULT curve fades 1->0 root-to-tip, which would
	# leave the tip radius 0 (nothing to depenetrate). Give every joint the
	# full 0.1 radius so the tip-vs-sphere assertion tests real collision.
	var flat_curve := Curve.new()
	flat_curve.add_point(Vector2(0.0, 1.0))
	flat_curve.add_point(Vector2(1.0, 1.0))
	settings_c.radius_curve = flat_curve
	anchor_c = _make_chain(bones_c, Vector3(0.0, 2.0, 0.0), Vector3(0.0, -BONE_LENGTH, 0.0))
	var body := StaticBody3D.new()
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.8
	shape_node.shape = sphere
	body.add_child(shape_node)
	body.position = Vector3.ZERO
	add_child(body)
	builder_c = _make_builder(bones_c, settings_c, [shape_node])
	rest_c = _positions(bones_c)

	print("--- rest positions (before) ---")
	_print_positions("A", bones_a)
	_print_positions("B", bones_b)
	_print_positions("C", bones_c)

func _default_settings() -> JiggleSettings:
	var settings := JiggleSettings.new()
	settings.gravity_multiplier = 1.0
	settings.friction = 0.4
	settings.angle_elasticity = 0.4
	settings.blend = 1.0
	settings.air_drag = 0.1
	settings.length_elasticity = 0.8
	return settings

func _make_chain(out_bones: Array[Node3D], origin: Vector3, offset: Vector3) -> Node3D:
	var anchor := Node3D.new()
	anchor.name = "ChainAnchor"
	anchor.position = origin
	add_child(anchor)
	var parent := anchor
	for i in 3:
		var bone := Node3D.new()
		bone.name = "Bone%d" % i
		parent.add_child(bone)
		bone.position = offset if i > 0 else Vector3.ZERO
		out_bones.append(bone)
		parent = bone
	return anchor

func _make_builder(bones: Array[Node3D], settings: JiggleSettings, rig_colliders: Array) -> JiggleRigBuilder:
	var builder := JiggleRigBuilder.new()
	builder.jiggle_bones = bones.duplicate()
	builder.jiggle_settings = settings
	for collider in rig_colliders:
		builder.colliders.append(collider)
	builder.animated = true
	builder.blend = 1.0
	builder.jiggle_update_mode = JiggleRigBuilder.JiggleUpdateMode.FIXED_UPDATE
	add_child(builder)
	return builder

func _positions(bones: Array[Node3D]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for bone in bones:
		out.append(bone.global_position)
	return out

func _print_positions(label: String, bones: Array[Node3D]) -> void:
	for i in bones.size():
		print("  %s bone%d: %s" % [label, i, bones[i].global_position])

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _check_finite(label: String, bones: Array[Node3D]) -> void:
	for i in bones.size():
		var p := bones[i].global_position
		_check(p.is_finite(), "%s bone%d position is not finite: %s" % [label, i, p])

func _evaluate() -> void:
	print("--- simulated positions (after %d physics frames) ---" % RUN_FRAMES)
	_print_positions("A", bones_a)
	_print_positions("B", bones_b)
	_print_positions("C", bones_c)

	# --- Rig A: gravity sag + length sanity + pinned root + teleport ---
	_check_finite("A", bones_a)
	var tip_a := bones_a[2].global_position
	var sag_a := 2.0 - tip_a.y
	print("A tip sag = %.4f (expect > 0.05)" % sag_a)
	_check(sag_a > 0.05, "A: no gravity sag (tip y = %.4f, expected < 1.95)" % tip_a.y)
	for i in 2:
		var length := bones_a[i + 1].global_position.distance_to(bones_a[i].global_position)
		print("A segment %d length = %.4f (rest %.2f)" % [i, length, BONE_LENGTH])
		_check(absf(length - BONE_LENGTH) < BONE_LENGTH * 0.35,
			"A: segment %d length %.4f outside elasticity of rest %.2f" % [i, length, BONE_LENGTH])
	var root_offset := bones_a[0].global_position.distance_to(anchor_a.global_position)
	_check(root_offset < 0.001,
		"A: root bone moved from its anchor by %.4f (root must only rotate)" % root_offset)
	var teleport_expected := Vector3(0.0, 2.0, 0.0) + TELEPORT_OFFSET
	_check(bones_a[0].global_position.x > 4.0,
		"A: teleport did not carry the rig (root x = %.4f)" % bones_a[0].global_position.x)
	_check(bones_a[0].global_position.distance_to(teleport_expected) < 0.001,
		"A: root not at teleported anchor %s, is %s" % [teleport_expected, bones_a[0].global_position])

	# --- Rig B: high angle elasticity confines bones to the target line ---
	_check_finite("B", bones_b)
	var tip_b := bones_b[2].global_position
	var confine_error := tip_b.distance_to(rest_b[2])
	print("B tip distance from target line rest = %.4f (expect < 0.05)" % confine_error)
	_check(confine_error < 0.05,
		"B: angle confinement failed, tip %.4f from target (expected < 0.05)" % confine_error)
	var sag_b := 2.0 - tip_b.y
	print("B tip sag = %.4f (expect < 0.03; A sagged %.4f)" % [sag_b, sag_a])
	_check(sag_b < 0.03, "B: confined chain sagged %.4f" % sag_b)
	_check(sag_a - sag_b > 0.05,
		"B: confinement did not contrast with default rig (sagA %.4f, sagB %.4f)" % [sag_a, sag_b])

	# --- Rig C: sphere depenetration keeps the sagging tip outside the collider ---
	_check_finite("C", bones_c)
	var sphere_center := Vector3.ZERO
	var sphere_radius := 0.8
	var tip_radius := 0.1  # flat radius curve: radius_multiplier * curve.sample(1.0)
	var dist_c := bones_c[2].global_position.distance_to(sphere_center)
	var limit_c := sphere_radius + tip_radius
	print("C tip distance from sphere center = %.4f (depenetration limit %.4f)" % [dist_c, limit_c])
	_check(dist_c > limit_c - 0.05,
		"C: tip penetrated sphere (dist %.4f < %.4f)" % [dist_c, limit_c])
	_check(dist_c < limit_c + 0.1,
		"C: tip never settled onto sphere (dist %.4f > %.4f)" % [dist_c, limit_c + 0.1])
	_check(bones_c[2].global_position.y < rest_c[2].y - 0.02,
		"C: tip did not sag toward the collider (y %.4f, rest %.4f)" % [bones_c[2].global_position.y, rest_c[2].y])
