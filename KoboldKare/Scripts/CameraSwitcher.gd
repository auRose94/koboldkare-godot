extends Node
## CameraSwitcher - Ported from Unity to Godot 4
## Handles switching between first-person, third-person, and free camera modes.

enum CameraMode { FIRST_PERSON, THIRD_PERSON, FREE_CAM }

@export var fps_canvas: CanvasLayer = null
@export var first_person_camera: Camera3D = null
@export var third_person_camera: Camera3D = null
@export var free_camera: Camera3D = null
@export var ui_slider: Control = null

var current_mode: CameraMode = CameraMode.FIRST_PERSON
var is_initialized := false
var is_animating := false

# References to player components (optional, can be filled via exports)
@export var player_controller: Node = null
@export var player_animator: Node = null
@export var ragdoll_system: Node = null

# FOV setting (simplified)
var fov_setting: float = 65.0

func _ready() -> void:
	# Ensure we have cameras assigned, otherwise try to find them
	if first_person_camera == null:
		first_person_camera = get_node_or_null("FirstPersonCamera")
	if third_person_camera == null:
		third_person_camera = get_node_or_null("ThirdPersonCamera")
	if free_camera == null:
		free_camera = get_node_or_null("FreeCamera")
	
	# Set initial camera
	_switch_camera(CameraMode.FIRST_PERSON)
	
	# Connect signals if ragdoll system exists
	if ragdoll_system and ragdoll_system.has_signal("ragdoll_toggled"):
		ragdoll_system.ragdoll_toggled.connect(_on_ragdoll_toggled)

func _process(delta: float) -> void:
	# Update UI slider position (simplified)
	if ui_slider:
		var target_x = -36.0 * (float(current_mode) + 0.5)
		ui_slider.position.x = lerp(ui_slider.position.x, target_x, delta * 2.0)
	
	# Handle input actions
	if Input.is_action_just_pressed("switch_camera"):
		var next_mode = (current_mode + 1) % 3
		_switch_camera(next_mode as CameraMode)
	if Input.is_action_just_pressed("first_person"):
		_switch_camera(CameraMode.FIRST_PERSON)
	if Input.is_action_just_pressed("third_person"):
		_switch_camera(CameraMode.THIRD_PERSON)
	if Input.is_action_just_pressed("free_camera"):
		_switch_camera(CameraMode.FREE_CAM)
	if Input.is_action_just_pressed("hide_hud"):
		_toggle_hud()

func _switch_camera(new_mode: CameraMode) -> void:
	if current_mode == new_mode:
		return
	current_mode = new_mode
	
	# Disable all cameras
	if first_person_camera:
		first_person_camera.current = false
	if third_person_camera:
		third_person_camera.current = false
	if free_camera:
		free_camera.current = false
	
	match current_mode:
		CameraMode.FIRST_PERSON:
			if first_person_camera:
				first_person_camera.current = true
			# Enable FPS canvas if present
			if fps_canvas:
				fps_canvas.visible = true
		CameraMode.THIRD_PERSON:
			if third_person_camera:
				third_person_camera.current = true
			if fps_canvas:
				fps_canvas.visible = false
		CameraMode.FREE_CAM:
			if free_camera:
				free_camera.current = true
			if fps_canvas:
				fps_canvas.visible = false
	
	# Update player controller input handling if needed
	if player_controller and player_controller.has_method("set_movement_enabled"):
		player_controller.set_movement_enabled(current_mode != CameraMode.FREE_CAM)

func _toggle_hud() -> void:
	if fps_canvas:
		fps_canvas.visible = not fps_canvas.visible

func _on_ragdoll_toggled(is_ragdolled: bool) -> void:
	# If in third person and ragdolled, maybe switch to a special camera? Simplified: ignore
	pass

func _on_kobold_size_changed(new_size: float) -> void:
	# Adjust camera distances if needed (simplified)
	pass

func _on_fov_changed(new_fov: float) -> void:
	fov_setting = new_fov
	# Apply to cameras if they have a fov property
	if first_person_camera:
		first_person_camera.fov = fov_setting
	if third_person_camera:
		third_person_camera.fov = fov_setting
	if free_camera:
		free_camera.fov = fov_setting