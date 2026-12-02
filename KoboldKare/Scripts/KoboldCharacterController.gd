extends CharacterBody3D

class_name KoboldCharacterController

## Quake/GoldSrc-style kinematic motor for the player kobold.
##
## Movement model (GoldSrc PM order, adapted to Godot units):
##   1. crouch update
##   2. jump FIRST (before friction — the bhop frame preserves speed; holding
##      jump auto-hops on landing, GoldSrc +jump behavior)
##   3. ApplyFriction (GoldSrc exponential: drop = control * friction * dt,
##      control = max(speed, stop_speed)) — grounded only
##   4. Accelerate — Quake Accelerate: ground uncapped, air wish-speed capped
##      at air_cap (air strafing / bunny-hop speed gain)
##   5. gravity when airborne
##   6. move_and_slide with MOTION_MODE_GROUNDED: the ENGINE is the single
##      grounding authority — floor snapping, slope projection and wall
##      clipping (corner/slope walking) all come from the engine, replacing
##      the old manual snap-teleport that fought move_and_slide (the "bop").
##   7. stair-step assist: blocked by a wall while grounded and moving ->
##      lift, retry horizontal, sweep down (GoldSrc PM_CheckStair / PM_Step).
##
## Units are meters; defaults keep the previous port's tuned speeds where
## they existed, with GoldSrc-style friction/accelerate semantics.

@export_group("Movement")
@export var speed: float = 8.0
@export var crouch_speed: float = 4.0
@export var walk_speed_multiplier: float = 0.5
@export var accel: float = 10.0          # GoldSrc sv_accelerate (m/s per s, scaled by wishspeed)
@export var crouch_accel: float = 5.0
@export var air_accel: float = 20.0
@export var air_speed_multiplier: float = 1.0
@export var air_cap: float = 0.4         # GoldSrc 30 u/s air wish-speed cap
@export var jump_velocity: float = 5.0
@export var gravity: float = 15.0        # GoldSrc-ish gravity in m/s^2
@export var speed_multiplier: float = 1.0
@export var auto_hop: bool = true        # holding jump re-jumps on landing

@export_group("GoldSrc friction")
@export var friction: float = 5.0        # exponential: drop = control * friction * dt
@export var crouch_friction: float = 8.0
@export var friction_multiplier: float = 1.0
@export var stop_speed: float = 1.9      # GoldSrc stopspeed (100 u)

@export_group("Grounding")
@export var step_height: float = 0.55    # GoldSrc 18 u stair step
@export var step_height_crouched: float = 0.4
@export var floor_stick_distance: float = 0.5   # downward snap while grounded (stair-step descent)
@export var walkable_layers: int = 1
@export var slope_max_angle_deg: float = 57.0   # Unity slope limit default 60, minus margin

@export_group("Crouch")
@export var crouch_height: float = 0.6

@export_group("References")
@export var audio: AudioStreamPlayer3D
@export var footland: AudioStreamPlayer3D
@export var collider_full_height: float = 0.0
@export var collision_full_height: float = 0.0
@export var collider_normal_center: Vector3 = Vector3.ZERO
@export var read_input: bool = true

var grounded: bool = false
var jumped: bool = false
var crouch_amount: float = 0.0
var ground_velocity: Vector3 = Vector3.ZERO
var ground_rigidbody: RigidBody3D = null
var grounded_memory: bool = false

## Inputs set by PlayerPossession when read_input is false.
var input_dir: Vector3 = Vector3.ZERO
var input_jump: bool = false
var input_walking: bool = false
var _target_crouched: float = 0.0
var _input_crouched: float = 0.0

var effective_speed: float = 0.0
var _capsule: CapsuleShape3D = null
var _initial_height: float = 0.0
var _snap_lock: float = 0.0              # floor snap disabled while jumping


func _ready() -> void:
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision != null:
		_capsule = collision.shape as CapsuleShape3D
		if _capsule != null:
			_initial_height = _capsule.height
			if collider_full_height <= 0.0:
				collider_full_height = _initial_height
			if collision_full_height <= 0.0:
				collision_full_height = _initial_height
			if collider_normal_center == Vector3.ZERO:
				collider_normal_center = collision.position
	# The engine owns grounding: floor detection, slope projection, wall clip,
	# snap — one authority instead of the manual snap that fought it.
	motion_mode = MOTION_MODE_GROUNDED
	up_direction = Vector3.UP
	floor_max_angle = deg_to_rad(slope_max_angle_deg)
	floor_snap_length = floor_stick_distance


## Grab/use input (Unity PlayerControls): LMB grab -> release drops,
## RMB activate -> release stops, Switch Grab Mode toggles multi-grab,
## Pull Grab Forward/Backward adjusts the hold distance while holding.
@export var grab_pull_speed: float = 2.0
var _multi_grab: bool = true
var _grabber: Node = null


func _unhandled_input(event: InputEvent) -> void:
	if _grabber == null:
		_grabber = get_node_or_null("Grabber")
	# Grab/use input stays live even in freecam (read_input off): the classic
	# KK freecam self-grab glitch requires it. Movement input below is what
	# read_input gates.
	if _grabber == null:
		return
	if event is InputEventMouseButton:
		var button_event := event as InputEventMouseButton
		match button_event.button_index:
			MOUSE_BUTTON_LEFT:
				if button_event.pressed:
					_grabber.try_grab(_multi_grab)
				else:
					_grabber.try_drop()
			MOUSE_BUTTON_RIGHT:
				if button_event.pressed:
					_grabber.try_activate()
				else:
					_grabber.try_stop_activate()
	elif event.is_action_pressed("Switch Grab Mode"):
		_multi_grab = not _multi_grab


func _physics_process(delta: float) -> void:
	_update_inputs()
	_update_crouch(delta)

	# --- pull-grab: adjust the hold distance while something is held.
	if _grabber != null and _grabber.get("grabbed_objects") != null \
			and not (_grabber.get("grabbed_objects") as Array).is_empty():
		var pull := (_action_strength(["Pull Grab Forward"]) - _action_strength(["Pull Grab Backward"])) \
				* grab_pull_speed * delta
		if pull != 0.0:
			var offset: Vector3 = _grabber.get("default_offset")
			offset.z = clampf(offset.z - pull, -3.5, -0.4)
			_grabber.set("default_offset", offset)

	if _snap_lock > 0.0:
		_snap_lock -= delta
	floor_snap_length = floor_stick_distance if _snap_lock <= 0.0 and velocity.y <= 0.0 else 0.0

	# --- jump BEFORE friction (GoldSrc: the jump tick skips friction, so a
	# frame-perfect hop keeps its ground speed; holding jump auto-hops).
	jumped = false
	if input_jump and is_on_floor():
		velocity.y = jump_velocity
		jumped = true
		_snap_lock = 0.2   # don't floor-stick while ascending

	# --- friction (GoldSrc ApplyFriction), grounded only.
	if is_on_floor():
		_apply_friction(delta)
	else:
		velocity.y -= gravity * delta

	# --- accelerate (Quake Accelerate: air wish-speed capped at air_cap).
	var direction := input_dir
	if direction.length_squared() > 0.0001:
		direction = direction.normalized()
		var wishspeed := _effective_speed()
		var acceleration := _effective_acceleration()
		if is_on_floor():
			_accelerate(direction, wishspeed, acceleration, delta)
		else:
			wishspeed *= air_speed_multiplier
			_accelerate(direction, wishspeed, air_accel, delta)

	# --- moving-platform carry (kept from the Unity port).
	if is_on_floor():
		velocity += ground_velocity

	var pre_slide_velocity := velocity
	move_and_slide()

	# --- stair/ledge step assist: grounded, moving, blocked by a wall.
	_try_step_up(pre_slide_velocity)

	grounded = is_on_floor()
	grounded_memory = grounded
	if grounded and not grounded_memory:
		_play_land_audio()
	ground_velocity = Vector3.ZERO
	ground_rigidbody = null
	input_jump = false


## GoldSrc PM_AddToTouched / ApplyFriction: exponential decay with a minimum
## "stop speed" so tiny speeds actually reach zero.
func _apply_friction(delta: float) -> void:
	var speed_2d := Vector2(velocity.x, velocity.z).length()
	if speed_2d < 0.001:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var control := maxf(speed_2d, stop_speed)
	var drop := control * _effective_friction() * delta
	var factor := maxf(speed_2d - drop, 0.0) / speed_2d
	velocity.x *= factor
	velocity.z *= factor


## C# KoboldCharacterController.Accelerate — Quake Accelerate. Airborne the
## wish speed caps at air_cap and the add is clamped by the speed still
## missing along the wish direction (this is what makes air strafing gain
## speed when the wish direction is perpendicular-ish to velocity).
func _accelerate(wishdir: Vector3, wishspeed: float, accel: float, delta: float) -> void:
	var wishspd := wishspeed
	if not is_on_floor():
		wishspd = minf(wishspd, air_cap)
	var currentspeed := velocity.dot(wishdir)
	var addspeed := wishspd - currentspeed
	if addspeed <= 0.0:
		return
	var accelspeed := minf(accel * wishspeed * delta, addspeed)
	velocity += accelspeed * wishdir


## GoldSrc PM_CheckStair-style step assist. When a grounded push is blocked by
## a wall whose top is within step height, add a small climb velocity instead
## of teleporting — the kobold arcs over the lip smoothly (no camera pop, no
## lifted-pose miss/retry). Falls back to nothing if the ledge top can't be
## measured (the wall slide already clips the frame, so a failed measurement
## just retries next tick).
func _try_step_up(pre_slide_velocity: Vector3) -> void:
	if not is_on_floor():
		return
	var horizontal := Vector3(pre_slide_velocity.x, 0.0, pre_slide_velocity.z)
	if horizontal.length_squared() < 0.5:
		return   # only assist a real push against the obstacle
	var wall_normal := Vector3.ZERO
	var wall_found := false
	for i in range(get_slide_collision_count()):
		var normal := get_slide_collision(i).get_normal()
		if normal.y < 0.7:   # a wall, not the floor
			wall_normal = normal
			wall_found = true
			break
	if not wall_found:
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var step := _effective_step_height()
	var feet_y := global_position.y - collider_full_height * 0.5
	var probe_horizontal := -wall_normal * 0.4   # over the obstacle's face
	var top_from := global_position + probe_horizontal + Vector3.UP * (step + 0.3)
	var top_to := top_from + Vector3.DOWN * (step * 2.0 + 0.5)
	var top_query := PhysicsRayQueryParameters3D.create(top_from, top_to, walkable_layers)
	top_query.exclude = [get_rid()]
	var top_hit := space.intersect_ray(top_query)
	if top_hit.is_empty():
		return   # ledge taller than the step; let the slide handle it
	var ledge_y: float = top_hit["position"].y
	var climb := ledge_y - feet_y
	if climb <= 0.02 or climb > step:
		return
	# climb arc: just enough vertical speed to crest the lip, horizontal push
	# restored so the frame after the crest carries over the ledge.
	velocity.y = sqrt(2.0 * gravity * climb) + 0.6
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	_snap_lock = 0.15


## Input action bindings: Rose's named map first, legacy snake_case names as
## fallbacks so the motor works against either mapping.
const ACTION_FORWARD: Array[String] = ["Move Forward", "move_forward"]
const ACTION_BACKWARD: Array[String] = ["Move Backward", "move_back"]
const ACTION_LEFT: Array[String] = ["Move Left", "move_left"]
const ACTION_RIGHT: Array[String] = ["Move Right", "move_right"]
const ACTION_JUMP: Array[String] = ["Jump", "jump"]
const ACTION_WALK: Array[String] = ["Walk", "walk"]
const ACTION_CROUCH_DOWN: Array[String] = ["Crouch Down", "crouch"]
const ACTION_CROUCH_UP: Array[String] = ["Crouch Up"]


func _action_pressed(names: Array[String]) -> bool:
	for action in names:
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			return true
	return false


func _action_strength(names: Array[String]) -> float:
	for action in names:
		if InputMap.has_action(action):
			return Input.get_action_strength(action)
	return 0.0


func _update_inputs() -> void:
	if not read_input:
		return
	var right_amount := _action_strength(ACTION_RIGHT) - _action_strength(ACTION_LEFT)
	var forward_amount := _action_strength(ACTION_FORWARD) - _action_strength(ACTION_BACKWARD)
	var camera := get_viewport().get_camera_3d()
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	if camera != null:
		forward = -camera.global_transform.basis.z
		right = camera.global_transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	if forward.length_squared() > 0.0:
		forward = forward.normalized()
	if right.length_squared() > 0.0:
		right = right.normalized()
	input_dir = right * right_amount + forward * forward_amount
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
	# Held (not just-pressed): GoldSrc +jump auto-hops on landing, which is
	# what makes bunny hopping playable. Taps still jump a single time.
	input_jump = _action_pressed(ACTION_JUMP)
	input_walking = _action_pressed(ACTION_WALK)
	_target_crouched = 1.0 if _action_pressed(ACTION_CROUCH_DOWN) else 0.0
	if _action_pressed(ACTION_CROUCH_UP):
		_target_crouched = 0.0


func _update_crouch(delta: float) -> void:
	_input_crouched = move_toward(_input_crouched, _target_crouched, delta * 10.0)
	if _capsule == null:
		crouch_amount = _input_crouched
		return
	var full_height := collider_full_height if collider_full_height > 0.0 else _initial_height
	_capsule.height = move_toward(_capsule.height, lerpf(full_height, crouch_height, _input_crouched), delta * 2.0)
	# Keep the feet planted: the capsule CENTER rides at height/2 above them,
	# otherwise shrinking the capsule lifts the kobold off the floor.
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision != null:
		collision.position.y = _capsule.height * 0.5   # feet stay on the floor
	crouch_amount = remap(_capsule.height, crouch_height, full_height, 1.0, 0.0)


func _effective_speed() -> float:
	var value := lerpf(speed, crouch_speed, crouch_amount)
	if is_on_floor() and input_walking:
		value *= walk_speed_multiplier
	effective_speed = value * speed_multiplier
	return effective_speed


func _effective_acceleration() -> float:
	var value := lerpf(accel, crouch_accel, crouch_amount)
	if is_on_floor() and input_walking:
		value *= walk_speed_multiplier
	return value


func _effective_step_height() -> float:
	return lerpf(step_height, step_height_crouched, crouch_amount)


func _effective_friction() -> float:
	return lerpf(friction, crouch_friction, round(crouch_amount)) * friction_multiplier


func set_input_crouched(value: float) -> void:
	_target_crouched = clampf(value, 0.0, 1.0)


func get_input_crouched() -> float:
	return _target_crouched


func _play_land_audio() -> void:
	var player := footland if footland != null else audio
	if player != null:
		player.play()


# ----- C# ISavable -----
func save(node: Dictionary = {}) -> void:
	node["targetCrouched"] = _input_crouched

func load(data: Dictionary = {}) -> void:
	if data.has("targetCrouched"):
		_target_crouched = clampf(float(data["targetCrouched"]), 0.0, 1.0)
