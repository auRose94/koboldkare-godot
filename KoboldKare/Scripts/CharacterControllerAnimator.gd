extends Node3D
class_name CharacterControllerAnimator

# CharacterControllerAnimator — ported from Unity CharacterControllerAnimator.cs
# to Godot 4. Drives the character's animation parameters from controller state
# (movement, crouch, look, hip), handles animation stations (coupling), and
# syncs look/hip/facing for remote peers.

signal animation_state_changed(animating: bool)

# C# Animator parameter names.
const CARRIED := "Carried"
const QUAFF := "Quaff"
const PENETRATION_SIZE := "PenetrationSize"
const SEX_FACE := "SexFace"
const ORGASM := "Orgasm"
const MAD_HAPPY := "MadHappy"
const MOVE_X := "MoveX"
const MOVE_Y := "MoveY"
const THRUST_X := "ThrustX"
const THRUST_Y := "ThrustY"
const SPEED := "Speed"
const JUMP := "Jump"
const GROUNDED := "Grounded"
const CROUCH_AMOUNT := "CrouchAmount"

# ----- Exports (C# serialized fields) -----
@export var jump_dust: GPUParticles3D
@export var walk_dust: GPUParticles3D
@export var head_transform: Node3D
@export var footstep_pack: AudioPack
@export var body: RigidBody3D
@export_range(0.0, 10.0) var crouched_animation_speed_multiplier: float = 0.5
@export_range(0.0, 10.0) var walking_animation_speed_multiplier: float = 2.5
@export_range(0.0, 10.0) var standing_animation_speed_multiplier: float = 0.13

var kobold: Kobold = null
var solver: ClassicIK = null
var current_station_set: IAnimationStationSet = null
var current_station: AnimationStation = null
var player_model: AnimationTree = null
var controller: KoboldCharacterController = null
var is_in_air: bool = false
var jumped: bool = false
var temp_dir: Vector3 = Vector3.ZERO

var input_should_face_eye: bool = false
var input_should_ignore_look_dir_change: bool = false
var look_modifier_memory: float = 0.5
var chest_look_memory: float = 0.5
var head_look_memory: float = 0.5

var facing_rot: float = 0.0
var networked_facing_rot: float = 0.0
var networked_facing_rot_diff: float = 0.0

var eye_rot: Vector2 = Vector2.ZERO
var speed_lerp: float = 0.0
var networked_eye_rot: Vector2 = Vector2.ZERO
var networked_angle: float = 0.0
var hip_vector_velocity: Vector2 = Vector2.ZERO
var hip_vector: Vector2 = Vector2.ZERO
var desired_hip_vector: Vector2 = Vector2.ZERO
var look_enabled: bool = true

var crouch_lerper: float = 0.0
var handler: LookAtHandler = null
var footstep_sound_manager: Node = null
var last_position: Vector3 = Vector3.ZERO
var animating: bool = false

var input_activate: bool = false
var input_grabbing: bool = false

# Internal animator parameter store (drives AnimationTree if present).
var _anim_params: Dictionary = {}


# ----- Animator parameter helpers -----
func set_param(name: String, value) -> void:
	_anim_params[name] = value
	if player_model != null and player_model is AnimationTree:
		var at := player_model as AnimationTree
		if at.active and at.has_method("set_parameter"):
			at.set_parameter(name, value)

func get_param(name: String, default = 0.0):
	return _anim_params.get(name, default)

func set_param_bool(name: String, value: bool) -> void:
	set_param(name, value)

func set_param_float(name: String, value: float) -> void:
	set_param(name, value)

# C# eyeDir => Quaternion.Euler(-eyeRot.y, eyeRot.x, 0) * Vector3.forward
func get_eye_dir() -> Vector3:
	var q := Quaternion(Vector3.UP, deg_to_rad(eye_rot.x)) * Quaternion(Vector3.RIGHT, deg_to_rad(-eye_rot.y))
	return q * Vector3.FORWARD


# ----- Public API -----
func set_look_enabled(enabled: bool) -> void:
	look_enabled = enabled

# C# SetLookRoutine coroutine.
func set_look_routine() -> void:
	var start_time := Time.get_ticks_msec() / 1000.0
	var duration := 1.0
	while Time.get_ticks_msec() / 1000.0 < start_time + duration:
		if handler != null:
			var target := 0.7 if look_enabled else 0.0
			handler.set_weight(lerpf(handler.get_weight(), target, 0.5))
		await get_tree().process_frame

func set_eye_rot(new_eye_rot: Vector2) -> void:
	eye_rot = new_eye_rot

func set_facing_direction(direction: Vector3) -> void:
	if direction.length_squared() < 0.0001:
		return
	facing_rot = _signed_angle(direction, Vector3.FORWARD, Vector3.DOWN)

func get_facing_direction() -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(facing_rot)) * Vector3.FORWARD

func try_get_animation_station_set() -> IAnimationStationSet:
	if not animating:
		return null
	return current_station_set

func set_head_transform(new_head: Node3D) -> void:
	head_transform = new_head

func set_visual_effect_sources(jump: Node, walk: Node) -> void:
	if jump is GPUParticles3D:
		jump_dust = jump
	if walk is GPUParticles3D:
		walk_dust = walk

func set_body(new_body: RigidBody3D) -> void:
	body = new_body

func set_player_model(new_model) -> void:
	if new_model is AnimationTree:
		player_model = new_model
	elif new_model is AnimationPlayer:
		player_model = null  # AnimationPlayer has no param tree; use internal store.
	# C# adds LookAtHandler / FootIK / HandIK / FootstepSoundManager / AnimatorExtender.
	if new_model is Node:
		_ensure_component(new_model, "LookAtHandler", func(n): handler = n)
		_ensure_component(new_model, "FootstepSoundManager", func(n): footstep_sound_manager = n)
		if footstep_pack != null and footstep_sound_manager != null and footstep_sound_manager.has_method("set_footstep_pack"):
			footstep_sound_manager.set_footstep_pack(footstep_pack)

func _ensure_component(host: Node, type_name: String, on_found: Callable) -> void:
	if host == null:
		return
	var found := host.find_children("*", type_name, true, false)
	if found.size() > 0:
		on_found.call(found[0])

func get_player_model():
	return player_model

func set_default_footstep_pack(new_pack: AudioPack) -> void:
	footstep_pack = new_pack
	if footstep_sound_manager != null and footstep_sound_manager.has_method("set_footstep_pack"):
		footstep_sound_manager.set_footstep_pack(footstep_pack)


# ----- Lifecycle -----
func _ready() -> void:
	temp_dir = Vector3.FORWARD
	if handler != null:
		handler.set_weight(0.7)
	look_enabled = true
	# Initialize animator params.
	set_param_bool(CARRIED, false)
	set_param_bool(QUAFF, false)
	set_param_float(PENETRATION_SIZE, 0.0)
	set_param_float(SEX_FACE, 0.0)
	set_param_float(ORGASM, 0.0)
	set_param_float(MAD_HAPPY, 0.0)
	set_param_float(MOVE_X, 0.0)
	set_param_float(MOVE_Y, 0.0)
	set_param_float(THRUST_X, 0.0)
	set_param_float(THRUST_Y, 0.0)
	set_param_float(SPEED, 0.0)
	set_param_bool(JUMP, false)
	set_param_bool(GROUNDED, true)
	set_param_float(CROUCH_AMOUNT, 0.0)
	last_position = global_position


func _find_kobold() -> Kobold:
	var node := get_parent()
	while node != null:
		if node is Kobold:
			return node
		node = node.get_parent()
	return null

func _find_controller() -> KoboldCharacterController:
	var node := get_parent()
	while node != null:
		if node is KoboldCharacterController:
			return node
		node = node.get_parent()
	return null

func _find_solver() -> ClassicIK:
	for child in find_children("*", "ClassicIK", true, false):
		return child
	return null

func _find_player_model() -> AnimationTree:
	for child in find_children("*", "AnimationTree", true, false):
		return child
	return null


func _connect_kobold_signals() -> void:
	if kobold == null:
		kobold = _find_kobold()
	if kobold == null:
		return
	if not controller:
		controller = _find_controller()
	if not solver:
		solver = _find_solver()
	if player_model == null:
		player_model = _find_player_model()
	if not head_transform:
		for child in find_children("*", "Node3D", true, false):
			if child.name.to_lower().contains("head"):
				head_transform = child
				break
	if kobold.has_signal("carried_changed") and not kobold.carried_changed.is_connected(_on_carried_changed):
		kobold.carried_changed.connect(_on_carried_changed)
	if kobold.has_signal("quaff") and not kobold.quaff.is_connected(_on_quaff):
		kobold.quaff.connect(_on_quaff)


func _on_carried_changed(new_carry: bool) -> void:
	set_param_bool(CARRIED, new_carry)

func _on_quaff() -> void:
	# C# playerModel.SetTrigger(Quaff) — pulse the param.
	set_param_bool(QUAFF, true)
	await get_tree().create_timer(0.1).timeout
	set_param_bool(QUAFF, false)


# ----- Animation stations -----
@rpc("any_peer", "call_local", "reliable")
func begin_animation_rpc(photon_view_id: int, animator_id: int) -> void:
	# C# resolves the PhotonView; in Godot we resolve by instance id.
	var set := _find_station_set(photon_view_id)
	if set == null:
		return
	var stations: Array = set.get_animation_stations()
	if animator_id < 0 or animator_id >= stations.size():
		return
	begin_animation(set, stations[animator_id])

func _find_station_set(instance_id: int) -> IAnimationStationSet:
	var root := get_tree().root if get_tree() != null else null
	if root == null:
		return null
	for node in _collect_nodes(root):
		if node != null and node.get_instance_id() == instance_id and node is IAnimationStationSet:
			return node
		if node != null and node is Node:
			for child in node.find_children("*", "Node", true, false):
				if child != null and child.get_instance_id() == instance_id and child is IAnimationStationSet:
					return child
	return null

func _collect_nodes(node: Node) -> Array:
	var result := [node]
	for child in node.get_children():
		if child is Node:
			result.append_array(_collect_nodes(child))
	return result

func begin_animation(set: IAnimationStationSet, station: AnimationStation) -> void:
	stop_animation()
	if kobold == null:
		kobold = _find_kobold()
	current_station_set = set
	current_station = station
	if station != null and "info" in station and station.info != null and station.info.user != null and station.info.user.has_method("stop_animation"):
		station.info.user.stop_animation()
	_animation_routine()

func _animation_routine() -> void:
	animating = true
	if solver != null:
		solver.enabled = true
	if controller != null:
		controller.set_physics_process(false)
	if kobold != null and kobold.body != null:
		kobold.body.freeze = true
	if solver != null and solver.has_method("initialize"):
		solver.initialize()
	if current_station != null and current_station.has_method("set_progress"):
		current_station.set_progress(0.0)
	if current_station != null and current_station.has_method("on_start_animation"):
		current_station.on_start_animation(kobold)
	var start_rotation := kobold.body.transform.basis if (kobold != null and kobold.body != null) else Basis.IDENTITY
	var start_time := Time.get_ticks_msec() / 1000.0
	var blend_duration := 1.0
	while Time.get_ticks_msec() / 1000.0 < start_time + blend_duration and animating:
		var t := (Time.get_ticks_msec() / 1000.0 - start_time) / blend_duration
		if solver != null and solver.has_method("force_blend"):
			solver.force_blend(t)
		if kobold != null and kobold.body != null and current_station is Node:
			kobold.body.transform.basis = start_rotation.slerp((current_station as Node).transform.basis, t)
		await get_tree().process_frame
	if solver != null and solver.has_method("force_blend"):
		solver.force_blend(1.0)
	await get_tree().create_timer(3.0).timeout
	var transition_duration := 3.0
	var start_transition := Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 < start_transition + transition_duration and animating:
		var t := (Time.get_ticks_msec() / 1000.0 - start_transition) / transition_duration
		if current_station != null and current_station.has_method("set_progress"):
			current_station.set_progress(lerpf(0.0, _random_sample(), t))
		await get_tree().process_frame
	while animating:
		if current_station != null and current_station.has_method("set_progress"):
			current_station.set_progress(_random_sample())
		await get_tree().process_frame
	stop_animation()

func _random_sample() -> float:
	# C# 1 + SmoothStep(0.1, 0.9, PerlinNoise(0, time*0.08)) * 2
	var t := Time.get_ticks_msec() / 1000.0
	var n := (sin(t * 0.08) + 1.0) * 0.5
	return 1.0 + smoothstep(0.1, 0.9, n) * 2.0

func is_animating() -> bool:
	return animating

@rpc("any_peer", "call_local", "reliable")
func stop_animation_rpc() -> void:
	stop_animation()

func stop_animation() -> void:
	if not animating:
		return
	animating = false
	_stop_animation_routine()
	if current_station != null and "info" in current_station and current_station.info != null and current_station.info.user == kobold:
		current_station.info.user = null
	current_station = null
	current_station_set = null
	animation_state_changed.emit(false)

func _stop_animation_routine() -> void:
	var duration := 1.0
	var start_time := Time.get_ticks_msec() / 1000.0
	var start_rotation := kobold.body.transform.basis if (kobold != null and kobold.body != null) else Basis.IDENTITY
	var end_rotation := Basis(Vector3.UP, deg_to_rad(eye_rot.x))
	while Time.get_ticks_msec() / 1000.0 < start_time + duration:
		var t := (Time.get_ticks_msec() / 1000.0 - start_time) / duration
		if solver != null and solver.has_method("force_blend"):
			solver.force_blend(1.0 - t)
		if kobold != null and kobold.body != null:
			kobold.body.transform.basis = start_rotation.slerp(end_rotation, t)
		await get_tree().process_frame
	if solver != null:
		if solver.has_method("force_blend"):
			solver.force_blend(0.0)
		solver.enabled = false
		if solver.has_method("clean_up"):
			solver.clean_up()
	if controller != null:
		controller.set_physics_process(true)
	if kobold != null and kobold.body != null:
		kobold.body.freeze = false


# ----- Hip / facing -----
func set_hip_vector(new_hip_vector: Vector2) -> void:
	desired_hip_vector = new_hip_vector.limit_length(1.0)

func get_hip_vector() -> Vector2:
	return desired_hip_vector


# ----- C# Update() -----
func _process(delta: float) -> void:
	_connect_kobold_signals()
	if not _is_mine():
		eye_rot = eye_rot.move_toward(networked_eye_rot, networked_angle * delta)
		facing_rot = lerpf(facing_rot, networked_facing_rot, clampf(networked_facing_rot_diff * delta, 0.0, 1.0))
	else:
		if controller != null:
			if controller.input_dir != Vector3.ZERO and not controller.input_walking and not input_activate and not input_grabbing:
				facing_rot = _signed_angle(controller.input_dir, Vector3.FORWARD, Vector3.DOWN)
			if (input_should_face_eye or input_activate or input_grabbing) and not controller.input_walking:
				facing_rot = eye_rot.x
	hip_vector = hip_vector.lerp(desired_hip_vector, 1.0 - exp(-20.0 * delta))
	if kobold != null:
		set_param_float(THRUST_X, hip_vector.x)
		set_param_float(THRUST_Y, hip_vector.y)
		var max_pen := 0.0
		set_param_float(PENETRATION_SIZE, clampf(max_pen * 4.0, 0.0, 1.0))
		if max_pen > 0.0:
			set_param_float(SEX_FACE, lerpf(get_param(SEX_FACE, 0.0), 1.0, delta * 2.0))
		else:
			set_param_float(SEX_FACE, lerpf(get_param(SEX_FACE, 0.0), 0.0, delta))
		var active_dicks: Array = kobold.active_dicks if "active_dicks" in kobold else []
		for dick_set in active_dicks:
			if dick_set != null and dick_set.dick != null and dick_set.dick.has_method("try_get_penetrable"):
				set_param_float(SEX_FACE, 1.0)
		var stim_max: float = float(kobold.stimulation_max) if "stimulation_max" in kobold else 10.0
		var stim: float = float(kobold.stimulation) if "stimulation" in kobold else 0.0
		var ratio := clampf(absf(stim / stim_max), 0.0, 1.0) if stim_max > 0.0 else 0.0
		set_param_float(ORGASM, ratio)
		set_param_float(MAD_HAPPY, ratio)
	if animating and current_station != null:
		if current_station.has_method("set_character"):
			current_station.set_character(solver)
	# Landing / jump dust.
	if controller != null and not controller.grounded:
		is_in_air = true
	else:
		if is_in_air:
			_trigger_dust(jump_dust)
			is_in_air = false
	if controller != null and jumped != controller.jumped and controller.jumped:
		jumped = controller.jumped
		_trigger_dust(jump_dust)
	elif controller != null:
		jumped = controller.jumped
	# Movement speed/dir.
	var velocity := (global_position - last_position) / maxf(delta, 0.000001)
	last_position = global_position
	var dir := velocity.normalized()
	# C# playerModel.transform.InverseTransformDirection(dir) -> local space.
	dir = (basis.inverse() * dir)
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0 else Vector3.ZERO
	var speed_target := Vector3(velocity.x, 0.0, velocity.z).length()
	var crouch := controller.get_input_crouched() if controller != null else 0.0
	speed_target *= lerpf(standing_animation_speed_multiplier, crouched_animation_speed_multiplier, crouch)
	if controller != null and controller.input_walking:
		speed_target *= walking_animation_speed_multiplier
	speed_lerp = move_toward(speed_lerp, speed_target, delta * 10.0)
	temp_dir = _rotate_towards(temp_dir, dir, delta * 10.0)
	set_param_float(MOVE_X, temp_dir.x)
	set_param_float(MOVE_Y, temp_dir.z)
	var scale_factor := lerpf(scale.x, 1.0, 0.5) if scale.x > 0.0 else 1.0
	set_param_float(SPEED, speed_lerp / scale_factor)
	if walk_dust != null:
		var dust_speed := velocity.length() * (1.0 if (controller != null and controller.grounded) else 0.0)
		walk_dust.amount = dust_speed
	set_param_bool(JUMP, controller.jumped if controller != null else false)
	set_param_bool(GROUNDED, controller.grounded if controller != null else true)
	crouch_lerper = move_toward(crouch_lerper, controller.crouch_amount if controller != null else 0.0, 3.0 * delta)
	set_param_float(CROUCH_AMOUNT, crouch_lerper)
	# Look.
	var look_pos: Vector3 = (head_transform.global_position if head_transform != null else global_position) + get_eye_dir()
	if not input_should_ignore_look_dir_change:
		look_modifier_memory = 1.0 - clampf(-get_eye_dir().dot(basis * Vector3.FORWARD), 0.0, 1.0)
		chest_look_memory = lerpf(0.5, 0.0, absf(eye_rot.y / 45.0))
		head_look_memory = lerpf(1.0, 0.5, absf(eye_rot.y / 90.0))
	if handler != null:
		handler.set_weight(move_toward(handler.get_weight(), 1.0 if look_enabled else 0.4, delta))
		if animating:
			if not input_should_ignore_look_dir_change and current_station != null:
				if current_station.has_method("set_look_at_position"):
					current_station.set_look_at_position(look_pos)
			if current_station != null and current_station.has_method("set_look_at_weight"):
				current_station.set_look_at_weight(look_modifier_memory * 0.5)
			if current_station != null and current_station.has_method("set_hip_offset"):
				current_station.set_hip_offset(hip_vector)
			handler.set_look_at_weight(handler.get_weight(), 0.0, head_look_memory * look_modifier_memory, 1.0 * look_modifier_memory, 0.4)
		else:
			handler.set_look_at_weight(handler.get_weight(), chest_look_memory * look_modifier_memory, head_look_memory * look_modifier_memory, 1.0 * look_modifier_memory, 0.4)
		if not input_should_ignore_look_dir_change:
			handler.set_look_at_position(look_pos)


# ----- C# FixedUpdate() -----
func _physics_process(_delta: float) -> void:
	if body == null:
		return
	var character_rot := Basis(Vector3.UP, deg_to_rad(facing_rot))
	var fdir: Vector3 = character_rot * Vector3.FORWARD
	var deflection_forgiveness_degrees := 12.0
	var forward: Vector3 = body.transform.basis * Vector3.FORWARD
	var cross: Vector3 = forward.cross(fdir)
	var angle_diff := maxf(_angle_degrees(forward, fdir) - deflection_forgiveness_degrees, 0.0)
	body.apply_torque(cross * (angle_diff * 3.0))


# ----- C# OnPhotonSerializeView -----
@rpc("any_peer", "call_remote", "reliable")
func _sync_state(eye_rot_v: Vector2, hip_v: Vector2, facing: float) -> void:
	networked_eye_rot = eye_rot_v
	if networked_eye_rot.x > eye_rot.x + 180.0:
		networked_eye_rot.x -= 360.0
	if networked_eye_rot.x < eye_rot.x - 180.0:
		networked_eye_rot.x += 360.0
	networked_angle = networked_eye_rot.distance_to(eye_rot)
	desired_hip_vector = hip_v
	networked_facing_rot = facing
	networked_facing_rot_diff = absf(networked_facing_rot - facing_rot)


# ----- C# Save / Load -----
func save(node = null, key := "") -> void:
	var root = node if node != null else {}
	if animating and current_station_set != null:
		root["currentStationSetID"] = current_station_set.get_instance_id() if current_station_set != null else -1
		if current_station_set != null and current_station != null:
			root["stationIndex"] = current_station_set.get_animation_stations().find(current_station)
		else:
			root["stationIndex"] = -1
	else:
		root["currentStationSetID"] = -1
		root["stationIndex"] = -1
	if node != null and key != "":
		node[key] = root

func load(node = null, key := "") -> void:
	if node == null:
		return
	var root: Dictionary = node[key] if (key != "" and node.has(key)) else node
	var station_set_id: int = int(root.get("currentStationSetID", -1))
	var station_index: int = int(root.get("stationIndex", -1))
	if station_set_id != -1:
		var set := _find_station_set(station_set_id)
		if set != null:
			var stations: Array = set.get_animation_stations()
			if station_index >= 0 and station_index < stations.size():
				begin_animation(set, stations[station_index])


# ----- Helpers -----
func _is_mine() -> bool:
	if kobold != null:
		return kobold.get_multiplayer_authority() == 1
	return (multiplayer == null or multiplayer.is_server()) if is_inside_tree() else true

func _trigger_dust(dust: GPUParticles3D) -> void:
	if dust != null:
		dust.restart()

static func _signed_angle(from: Vector3, to: Vector3, axis: Vector3) -> float:
	var d := from.normalized().dot(to.normalized())
	var cross := from.normalized().cross(to.normalized())
	var angle := rad_to_deg(acos(clampf(d, -1.0, 1.0)))
	if cross.dot(axis) < 0.0:
		angle = -angle
	return angle

static func _angle_degrees(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(acos(clampf(a.normalized().dot(b.normalized()), -1.0, 1.0)))

# C# Vector3.RotateTowards — rotate current toward target by at most max_step degrees.
static func _rotate_towards(current: Vector3, target: Vector3, max_step: float) -> Vector3:
	if current.length_squared() < 0.0001:
		return target.normalized()
	if target.length_squared() < 0.0001:
		return current
	var c := current.normalized()
	var t := target.normalized()
	var d := clampf(c.dot(t), -1.0, 1.0)
	var angle := acos(d)  # radians
	if angle < 0.0001:
		return t
	var max_rad := deg_to_rad(max_step)
	var frac := minf(1.0, max_rad / angle)
	# Slerp between the two directions by fraction (close enough for blend params).
	return c.lerp(t, frac).normalized()
