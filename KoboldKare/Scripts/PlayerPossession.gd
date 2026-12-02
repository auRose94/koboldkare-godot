extends Node
class_name PlayerPossession

# PlayerPossession — ported from Unity PlayerPossession.cs to Godot 4.
# Routes input to the KoboldCharacterController, Grabber, PrecisionGrabber and
# CharacterControllerAnimator. Handles grab modes, camera/hip tracking,
# ragdoll toggling, and the local-only UI.

signal player_died(position: Vector3)

# ----- Exports (C# serialized fields) -----
@export var coyote_time: float = 0.2
@export var default_multi_grab_switch_frames: int = 15
@export var user: User
@export var die_prefab: PackedScene
@export var dick_erection_hidable: Node
@export var local_game_objects: Array = []
@export var grab_prompt: Node
@export var mouse_sensitivity: float = 1.0
@export var activate_ui: Array = []
@export var throw_ui: Array = []
@export var freeze_ui: Array = []
@export var shift_grab_ui: Array = []
@export var multi_grab_switch_ui: Array = []

# ----- State (C# fields) -----
var movement_enabled: bool = true
var input_ragdolled: bool = false
var switched_mode: bool = false
var pause_input: bool = false
var rotating: bool = false
var grabbing: bool = false
var tracking_hip: bool = false
var multi_grab_switch_timer: int = 0
var multi_grab_mode: bool = true
var last_crouch_value: float = 0.0
var _pending_mouse_delta: Vector2 = Vector2.ZERO

# ----- Resolved references -----
var cached_kobold: Kobold = null
var controller: KoboldCharacterController = null
var character_controller_animator: CharacterControllerAnimator = null
var p_grabber: PrecisionGrabber = null
var grabber: Grabber = null
var body: RigidBody3D = null
var animator: AnimationTree = null

static var player_instance: PlayerPossession = null


# ----- C# static TryGetPlayerInstance -----
static func try_get_player_instance() -> PlayerPossession:
	return player_instance


# ----- Kobold property (C# lazy GetComponentInParent<Kobold>) -----
func get_kobold() -> Kobold:
	if cached_kobold == null or not is_instance_valid(cached_kobold):
		cached_kobold = _find_parent_kobold()
	return cached_kobold


func is_active() -> bool:
	# C# activeInHierarchy — a plain Node has no visibility, so tree-presence is the check.
	return is_node_ready() and is_inside_tree()

func set_movement_enabled(new_movement_enabled: bool) -> void:
	movement_enabled = new_movement_enabled


# ----- Lifecycle -----
func _ready() -> void:
	controller = _find_parent(KoboldCharacterController)
	character_controller_animator = _find_parent(CharacterControllerAnimator)
	if controller != null:
		p_grabber = _find_child(controller, PrecisionGrabber)
		grabber = _find_child(controller, Grabber)
		body = _find_rigidbody(controller)
		animator = _find_animation_tree(controller)
	# Connect grabber/precision-grabber UI signals.
	if grabber != null:
		grabber.activate_ui_changed.connect(_on_activate_change)
		grabber.throw_ui_changed.connect(_on_throw_change)
	if p_grabber != null:
		p_grabber.active_ui_changed.connect(_on_shift_grab_change)
		p_grabber.freeze_ui_changed.connect(_on_freeze_change)
	if grabber != null and controller != null:
		grabber.player = get_kobold()


func _enter_tree() -> void:
	player_instance = self
	_set_local_objects_visible(true)


func _exit_tree() -> void:
	if player_instance == self:
		player_instance = null
	_set_local_objects_visible(false)
	# C# emits the death position.  PlayerPossession is a plain Node (no
	# global_position), so use the possessed kobold's world position.
	var death_pos := Vector3.ZERO
	var kobold = get_kobold()
	if kobold != null and is_instance_valid(kobold):
		death_pos = kobold.global_position
		if die_prefab != null and kobold.get_multiplayer_authority() == 1:
			var inst := die_prefab.instantiate()
			inst.global_position = kobold.global_position
			get_tree().root.call_deferred("add_child", inst)
	player_died.emit(death_pos)


func _find_parent_kobold() -> Kobold:
	var node := get_parent()
	while node != null:
		if node is Kobold:
			return node
		node = node.get_parent()
	return null


# GDScript disallows a variable on the right of `is`, so match by script identity.
func _matches_type(node: Node, what) -> bool:
	if what == null or node == null:
		return false
	return node.get_script() == what


func _find_parent(what) -> Node:
	var node := get_parent()
	while node != null:
		if _matches_type(node, what):
			return node
		node = node.get_parent()
	return null


func _find_child(host: Node, what) -> Node:
	if host == null:
		return null
	for child in host.get_children():
		if _matches_type(child, what):
			return child
	var found := host.find_children("*", String(what), true, false)
	if found.size() > 0:
		return found[0]
	return null


func _find_rigidbody(host: Node) -> RigidBody3D:
	if host == null:
		return null
	if host is RigidBody3D:
		return host
	for child in host.find_children("*", "RigidBody3D", true, false):
		return child
	return null


func _find_animation_tree(host: Node) -> AnimationTree:
	if host == null:
		return null
	for child in host.find_children("*", "AnimationTree", true, false):
		return child
	return null


# ----- Input routing -----
func _unhandled_input(event: InputEvent) -> void:
	if not is_active() or not movement_enabled:
		return
	if not _is_local_authority():
		return

	# Mouse motion -> rotate grabbed object / track hip.
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		var delta := motion.relative * mouse_sensitivity
		_pending_mouse_delta += delta
		if rotating and p_grabber != null and p_grabber.has_grab():
			p_grabber.try_rotate(delta)
		elif tracking_hip and character_controller_animator != null:
			character_controller_animator.set_hip_vector(
				character_controller_animator.get_hip_vector() + delta * 0.002
			)
		return

	if event.is_action_pressed("jump"):
		_on_jump_input(true)
	elif event.is_action_released("jump"):
		_on_jump_input(false)
	elif event.is_action_pressed("grab"):
		_on_grab_input(true)
	elif event.is_action_released("grab"):
		_on_grab_input(false)
	elif event.is_action_pressed("switch_grab_mode"):
		_on_shift_mode(true)
	elif event.is_action_pressed("walk") or event.is_action_pressed("Walk"):
		if controller != null:
			controller.input_walking = true
	elif event.is_action_released("walk") or event.is_action_released("Walk"):
		if controller != null:
			controller.input_walking = false
	elif event.is_action_pressed("release"):
		_on_grab_released()
	elif event.is_action_pressed("throw"):
		_throw()
	elif event.is_action_pressed("use") or event.is_action_pressed("Use"):
		_on_use_input()
	elif event.is_action_pressed("Unfreeze") or event.is_action_pressed("unfreeze"):
		if p_grabber != null:
			p_grabber.try_unfreeze()
	elif event.is_action_pressed("grab_push_pull"):
		_on_grab_push_pull(event)
	elif event.is_action_pressed("crouch_up") or event.is_action_pressed("crouch_down"):
		_on_crouch_adjust(event)
	elif event.is_action_pressed("rotate_hips"):
		tracking_hip = true
	elif event.is_action_released("rotate_hips"):
		tracking_hip = false
	elif event.is_action_pressed("fire") or event.is_action_pressed("ActivateGrab"):
		_on_activate_grab(true)
	elif event.is_action_released("fire") or event.is_action_released("ActivateGrab"):
		_on_activate_grab(false)
	elif event.is_action_pressed("Ragdoll") or event.is_action_pressed("ragdoll"):
		_on_ragdoll_input(true)
	elif event.is_action_released("Ragdoll") or event.is_action_released("ragdoll"):
		_on_ragdoll_input(false)
	elif event.is_action_pressed("Pause"):
		_on_pause_input()
	elif event.is_action_pressed("change_camera") or event.is_action_pressed("switch_camera"):
		_on_change_camera()
	elif event.is_action_pressed("gib"):
		_gib()


# ----- C# input handlers -----
func _on_jump_input(pressed: bool) -> void:
	if not is_active() or not movement_enabled:
		return
	if controller != null:
		controller.input_jump = pressed
	if not _is_local_authority():
		set_multiplayer_authority(multiplayer.get_unique_id() if multiplayer != null else 1)

func _on_grab_input(pressed: bool) -> void:
	if character_controller_animator != null:
		character_controller_animator.input_grabbing = pressed
	grabbing = pressed
	if pressed and switched_mode and p_grabber != null:
		p_grabber.try_grab()
	elif not pressed:
		_on_grab_released()

func _on_grab_released() -> void:
	if character_controller_animator != null:
		character_controller_animator.input_grabbing = false
	grabbing = false
	if grabber != null:
		grabber.try_drop()
	if p_grabber != null:
		p_grabber.try_drop()

func _throw() -> void:
	if grabber != null:
		# Non-weapon grabs throw on release; weapons fire.
		grabber.try_activate()
		grabber.try_stop_activate()
		_set_ui_array(throw_ui, false)

func _on_use_input() -> void:
	if user != null and user.has_method("Use"):
		user.Use()

func _on_shift_mode(shift: bool) -> void:
	switched_mode = shift
	PrecisionGrabber.set_pin_visibility(shift)
	if p_grabber != null:
		p_grabber.set_preview_state(shift)
	if not shift:
		_pause_input_for_seconds(0.5)
		if multi_grab_switch_timer > 0 and _ui_visible(multi_grab_switch_ui, 0):
			multi_grab_mode = not multi_grab_mode
			if multi_grab_switch_ui.size() > 1:
				multi_grab_switch_ui[1].visible = multi_grab_mode
			if multi_grab_switch_ui.size() > 2:
				multi_grab_switch_ui[2].visible = not multi_grab_mode
	else:
		multi_grab_switch_timer = default_multi_grab_switch_frames

func _on_grab_push_pull(event: InputEvent) -> void:
	if p_grabber == null:
		return
	var delta := 0.0
	if event is InputEventMouseButton:
		# C# mouse branch: TryAdjustDistance(delta * 0.0005f) (cs:395).
		delta = 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
		p_grabber.try_adjust_distance(delta * 0.0005)
	elif event is InputEventJoypadMotion:
		# C# non-mouse branch: TryAdjustDistance(delta * 0.25f) (cs:398).
		p_grabber.try_adjust_distance(event.axis_value * 0.25)

func _on_crouch_adjust(event: InputEvent) -> void:
	if not movement_enabled or controller == null:
		return
	if event is InputEventMouseButton:
		var delta := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
		if p_grabber == null or not p_grabber.try_adjust_distance(0.0):
			# C# (cs:409): SetInputCrouched(GetInputCrouched() - delta * 0.0005f).
			controller.set_input_crouched(controller.get_input_crouched() - delta * 0.0005)
	elif event is InputEventJoypadMotion:
		if p_grabber == null or not p_grabber.try_adjust_distance(0.0):
			controller.set_input_crouched(event.axis_value)

func _on_activate_grab(pressed: bool) -> void:
	if pressed:
		if grabber != null:
			grabber.try_activate()
		if p_grabber != null:
			p_grabber.try_freeze()
		if character_controller_animator != null:
			character_controller_animator.input_activate = true
		_pause_input_for_seconds(0.5)
	else:
		if grabber != null:
			grabber.try_stop_activate()
		if character_controller_animator != null:
			character_controller_animator.input_activate = false

# C# OnRagdollInput: performed -> PushRagdoll RPC (RpcTarget.All) and
# inputRagdolled = true; canceled -> PopRagdoll RPC and inputRagdolled =
# false.  Hold-to-ragdoll, release-to-stand (not a toggle).
func _on_ragdoll_input(pressed: bool) -> void:
	input_ragdolled = pressed
	var kobold := get_kobold()
	if kobold == null:
		return
	var ragdoller := _find_ragdoller(kobold)
	if ragdoller == null:
		return
	if pressed:
		if ragdoller.has_method("push_ragdoll"):
			ragdoller.push_ragdoll()
			if multiplayer != null and multiplayer.has_multiplayer_peer():
				# TODO(rpc): C# RpcTarget.All; push_ragdoll_rpc is call_remote,
				# so the local push_ragdoll() above covers the caller.
				ragdoller.rpc("push_ragdoll_rpc")
	elif ragdoller.has_method("pop_ragdoll"):
		ragdoller.pop_ragdoll()
		if multiplayer != null and multiplayer.has_multiplayer_peer():
			# TODO(rpc): C# RpcTarget.All; see note above.
			ragdoller.rpc("pop_ragdoll_rpc")

# C# OnApplicationFocus: releases a stuck ragdoll when focus returns (the
# Ragdoll.canceled edge is missed while the app is unfocused).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and input_ragdolled:
		input_ragdolled = false
		var kobold := get_kobold()
		if kobold == null:
			return
		var ragdoller := _find_ragdoller(kobold)
		if ragdoller != null and ragdoller.has_method("pop_ragdoll"):
			ragdoller.pop_ragdoll()
			if multiplayer != null and multiplayer.has_multiplayer_peer():
				ragdoller.rpc("pop_ragdoll_rpc")

func _find_ragdoller(kobold: Kobold) -> Node:
	for child in kobold.get_children():
		if child != null and child.has_method("push_ragdoll"):
			return child
	return null

func _on_pause_input() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_change_camera() -> void:
	# Cycle camera modes (FirstPerson -> ThirdPerson -> FreeCam).
	var camera := OrbitCamera.get_camera()
	if camera == null:
		return
	# Minimal cycle: toggle a mode flag on the camera if it supports it.
	if camera.has_method("cycle_mode"):
		camera.cycle_mode()

func _gib() -> void:
	var kobold := get_kobold()
	if kobold != null:
		kobold.queue_free()


# ----- C# PauseInputForSeconds -----
func _pause_input_for_seconds(delay: float) -> void:
	pause_input = true
	await get_tree().create_timer(delay).timeout
	pause_input = false


# ----- C# PlayerProcessing (continuous) -----
func _process(delta: float) -> void:
	if not is_active() or not movement_enabled:
		return
	if not _is_local_authority():
		return
	if controller == null:
		return

	# Cursor lock guard (C# Cursor.lockState check).
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		controller.input_dir = Vector3.ZERO
		controller.input_jump = false
		OrbitCamera.set_tracking(false)
		return

	# Crouch (C# Update: Crouch.ReadValue -> SetInputCrouched).
	var new_crouch := Input.get_action_strength("Crouch")
	if not is_equal_approx(last_crouch_value, new_crouch):
		controller.set_input_crouched(new_crouch)
		last_crouch_value = new_crouch

	# Erection (C# ErectionUp/Down): guard is (up - down) != 0, but the pump
	# amount is (up - down*2) — down shrinks twice as hard (PlayerPossession.cs:224).
	var erection_up := Input.get_action_strength("dick_size_up") + Input.get_action_strength("erection_up")
	var erection_down := Input.get_action_strength("dick_size_down") + Input.get_action_strength("erection_down")
	if erection_up - erection_down != 0.0:
		var kobold := get_kobold()
		if kobold != null and kobold.has_method("pump_up_dick"):
			kobold.pump_up_dick((erection_up - erection_down * 2.0) * delta * 0.3)

	# Mouse delta consumption for rotation/hip (accumulated in _unhandled_input).
	if _pending_mouse_delta != Vector2.ZERO:
		var md := _pending_mouse_delta
		_pending_mouse_delta = Vector2.ZERO
		var rotating_prop := false
		if rotating and p_grabber != null:
			rotating_prop = p_grabber.try_rotate(md * mouse_sensitivity)
		if tracking_hip and not rotating_prop and character_controller_animator != null:
			character_controller_animator.set_hip_vector(
				character_controller_animator.get_hip_vector() + md * 0.002
			)
		if rotating or rotating_prop or tracking_hip:
			OrbitCamera.set_tracking(false)
		else:
			OrbitCamera.set_tracking(true)

	# Multi-grab switch timer.
	if multi_grab_switch_timer > 0:
		multi_grab_switch_timer -= 1

	# Auto-grab when holding and not in precision mode (C# grabbing && !switchedMode && !pGrabber.HasGrab).
	if not pause_input:
		if grabbing and not switched_mode and (p_grabber == null or not p_grabber.has_grab()):
			if grabber != null:
				grabber.try_grab(multi_grab_mode)

	# Cancel animation on jump/gib/ragdoll/cancel (C# shouldCancelAnimation).
	var should_cancel := false
	should_cancel = should_cancel or Input.is_action_pressed("jump")
	should_cancel = should_cancel or Input.is_action_pressed("gib")
	should_cancel = should_cancel or Input.is_action_pressed("Ragdoll")
	if should_cancel and character_controller_animator != null:
		character_controller_animator.stop_animation()

	# Movement wish direction (C# wishDir = characterRot*fwd*move.z + characterRot*right*move.x).
	var ix := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var iz := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back") - Input.get_action_strength("move_backward")
	var aim := OrbitCamera.get_player_intended_screen_aim()
	var character_rot := Basis(Vector3.UP, deg_to_rad(aim.x))
	var wish_dir: Vector3 = character_rot * (Vector3.FORWARD * iz) + character_rot * (Vector3.RIGHT * ix)
	wish_dir.y = 0.0
	if movement_enabled:
		controller.input_dir = wish_dir
	else:
		controller.input_dir = Vector3.ZERO

	# Eye rotation (C# characterControllerAnimator.SetEyeRot(OrbitCamera.GetPlayerIntendedScreenAim)).
	if character_controller_animator != null:
		character_controller_animator.set_eye_rot(OrbitCamera.get_player_intended_screen_aim())

	# Dick erection visibility (C# activeDicks check).
	var kobold := get_kobold()
	if kobold != null and dick_erection_hidable != null:
		var active := 0
		if "active_dicks" in kobold:
			active = (kobold.active_dicks as Array).size()
		dick_erection_hidable.visible = active > 0

	# Multi-grab switch UI (C# grabCount > 1).
	if kobold != null and kobold.has_method("get_genes") and multi_grab_switch_ui.size() > 0:
		var genes = kobold.get_genes()
		var grab_count := int(genes.grab_count) if genes != null else 1
		multi_grab_switch_ui[0].visible = grab_count > 1


# ----- UI helpers -----
func _on_activate_change(new_status: bool) -> void:
	_set_ui_array(activate_ui, new_status)

func _on_throw_change(new_status: bool) -> void:
	_set_ui_array(throw_ui, new_status)

func _on_freeze_change(new_status: bool) -> void:
	_set_ui_array(freeze_ui, new_status)

func _on_shift_grab_change(new_status: bool) -> void:
	_set_ui_array(shift_grab_ui, new_status)

func _set_ui_array(ui_array: Array, status: bool) -> void:
	for ui in ui_array:
		if ui is Node and ui.visible != status:
			ui.visible = status

func _ui_visible(ui_array: Array, index: int) -> bool:
	if index < 0 or index >= ui_array.size():
		return false
	var ui: Variant = ui_array[index]
	return ui is Node and ui.visible

func _set_local_objects_visible(vis: bool) -> void:
	for obj in local_game_objects:
		if obj is Node:
			obj.visible = vis

func _is_local_authority() -> bool:
	return (multiplayer == null or multiplayer.is_server()) if is_inside_tree() else true
