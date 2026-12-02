extends Camera3D
## First-person kobold eyes (default camera) + three view modes.
##
## Modes cycled by "Change Camera" (and selected directly):
##   FIRST_PERSON (default) — mouse yaw rotates the PLAYER body (WASD stays
##     view-relative), pitch local + clamped.
##   THIRD_PERSON — the orbit camera (ThirdPersonCamera.gd) takes the view.
##   FREE — a detached noclip freecam that flies with the movement keys while
##     the player stands still (read_input off until the mode changes).
##
## Mouse deltas are accumulated and consumed with an exponential
## responsiveness factor: high (default 30) feels ~raw, lower smooths.

@export var mouse_sensitivity: float = 0.003
@export var min_pitch: float = -1.45
@export var max_pitch: float = 1.45
@export var look_responsiveness: float = 30.0   # ~raw; drop to ~10 for smoothing
@export var free_fly_speed: float = 14.0

enum ViewMode { FIRST_PERSON, THIRD_PERSON, FREE }

var mode: ViewMode = ViewMode.FIRST_PERSON
var _pitch: float = 0.0
var _pending_look: Vector2 = Vector2.ZERO
var _third_person: Camera3D = null
var _third_person_script: Script = null
var _free_cam: Camera3D = null
var event_action_pressed: Dictionary = {}


func _ready() -> void:
	_third_person = get_node_or_null("../Camera") as Camera3D
	if _third_person != null:
		_third_person_script = _third_person.get_script()
	_set_first_person(true)


func _input(event: InputEvent) -> void:
	for action in ["First Person", "Third Person", "Free Camera", "Change Camera"]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			event_action_pressed[action] = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (current or mode == ViewMode.FREE):
		var scaled := Vector2(
			-event.relative.x * mouse_sensitivity,
			-event.relative.y * mouse_sensitivity)
		_pending_look += scaled   # consumed in _process (player or freecam)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The look math itself (yaw on the player body, pitch local) — split from the
## captured-mouse guard so the headless gate can drive it directly.
func apply_look(yaw_delta: float, pitch_delta: float) -> void:
	var parent_node := get_parent() as Node3D
	if parent_node != null:
		parent_node.rotate_y(yaw_delta)
	_pitch = clampf(_pitch + pitch_delta, min_pitch, max_pitch)
	rotation.x = _pitch


var _eye_base_y: float = 1.55


func _process(delta: float) -> void:
	# First-person eyes follow the crouch (capsule 1.78 -> 0.6; eyes 1.55 -> ~0.55)
	var parent_node := get_parent() as Node
	if parent_node != null and mode == ViewMode.FIRST_PERSON:
		var crouch_value: Variant = parent_node.get("crouch_amount")
		var crouch: float = float(crouch_value) if crouch_value != null else 0.0
		position.y = _eye_base_y - crouch * 1.0
	# --- mode switching.
	if event_action_pressed.has("First Person"):
		_set_mode(ViewMode.FIRST_PERSON)
	elif event_action_pressed.has("Third Person"):
		_set_mode(ViewMode.THIRD_PERSON)
	elif event_action_pressed.has("Free Camera"):
		_set_mode(ViewMode.FREE)
	elif event_action_pressed.has("Change Camera"):
		match mode:
			ViewMode.FIRST_PERSON:
				_set_mode(ViewMode.THIRD_PERSON)
			ViewMode.THIRD_PERSON:
				_set_mode(ViewMode.FREE)
			_:
				_set_mode(ViewMode.FIRST_PERSON)
	event_action_pressed.clear()

	# --- smoothed look consumption.
	if _pending_look.length_squared() > 0.0000001 and (current or mode == ViewMode.FREE):
		var take := _pending_look * (1.0 - exp(-delta * look_responsiveness))
		_pending_look -= take
		if mode == ViewMode.FREE:
			var fly := _free_cam if _free_cam != null else self
			fly.rotate_y(take.x)
			fly.rotation.x = clampf(fly.rotation.x + take.y, min_pitch, max_pitch)
		else:
			apply_look(take.x, take.y)

	# --- freecam flight (movement keys fly the camera, player frozen).
	if mode == ViewMode.FREE and _free_cam != null and _free_cam.current:
		var direction := Vector3(
			_axis(["Move Right"]) - _axis(["Move Left"]),
			0.0,
			_axis(["Move Backward"]) - _axis(["Move Forward"]))
		if direction.length_squared() > 0.0:
			direction = (_free_cam.global_transform.basis * direction.normalized()) * free_fly_speed
			_free_cam.global_position += direction * delta


func _axis(names: Array[String]) -> float:
	for action in names:
		if InputMap.has_action(action):
			return Input.get_action_strength(action)
	return 0.0


func _set_mode(new_mode: ViewMode) -> void:
	mode = new_mode
	var player := get_parent()
	match mode:
		ViewMode.FIRST_PERSON:
			current = true
			if _free_cam != null:
				_free_cam.current = false
			if _third_person != null:
				_third_person.current = false
				_third_person.set("enabled", false)
			if player != null and player is Node:
				player.set("read_input", true)
		ViewMode.THIRD_PERSON:
			current = false
			if _free_cam != null:
				_free_cam.current = false
			if _third_person != null:
				_third_person.set("enabled", true)
				_third_person.current = true
			if player != null and player is Node:
				player.set("read_input", true)
		ViewMode.FREE:
			current = false
			if _third_person != null:
				_third_person.set("enabled", false)
				_third_person.current = false
			if _free_cam == null:
				_free_cam = Camera3D.new()
				_free_cam.name = "FreeCam"
				_free_cam.top_level = true
				add_child(_free_cam)
			_free_cam.global_transform = global_transform
			_free_cam.current = true
			if player != null and player is Node:
				player.set("read_input", false)   # the camera flies; the body waits


func _set_first_person(first_person: bool) -> void:
	_set_mode(ViewMode.FIRST_PERSON if first_person else ViewMode.THIRD_PERSON)
