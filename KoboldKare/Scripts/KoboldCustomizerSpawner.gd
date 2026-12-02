extends Node3D
# KoboldCustomizerSpawner - Ported from Unity to Godot 4

# Exported settings
@export var player_setting: String = "player"
@export var player_prefab_database: Dictionary = {}  # Maps key -> PackedScene

# Internal references
var player: Node3D = null
var mod_manager_ready: bool = false
var shoulder_pivot: Node3D = null
var butt_pivot: Node3D = null
var camera_configuration: Variant = null

# Simulated mod manager state
static var mods_ready := false

func _ready() -> void:
	# Simulate mod loading (replace with real ModManager in full port)
	await _simulate_mod_loading()

	# Create camera pivots
	shoulder_pivot = Node3D.new()
	shoulder_pivot.name = "ShoulderCamPivot"
	add_child(shoulder_pivot)
	shoulder_pivot.visible = false

	butt_pivot = Node3D.new()
	butt_pivot.name = "ButtPivot"
	add_child(butt_pivot)
	butt_pivot.visible = false

	camera_configuration = CustomCameraBlend.new()
	camera_configuration.set_pivots(shoulder_pivot, butt_pivot, 0.5)

	# Start player spawning
	_finished_loading()

func _simulate_mod_loading() -> void:
	# Simulate async loading (e.g., mods loading)
	await get_tree().create_timer(0.1).timeout
	mod_manager_ready = true

func _finished_loading() -> void:
	_on_changed_player()
	# In a full port, connect to prefab database changes here
	# player_prefab_database.connect("changed", _on_changed_prefab_database)

func _exit_tree() -> void:
	# Cleanup
	if player:
		player.queue_free()
	if camera_configuration:
		OrbitCamera.remove_configuration(camera_configuration)

func _on_changed_prefab_database(_infos = null) -> void:
	_ensure_mods_are_loaded_then_change_player()

func _on_changed_player(_new_value: int = -1) -> void:
	_ensure_mods_are_loaded_then_change_player()

func _ensure_mods_are_loaded_then_change_player() -> void:
	# Clean up existing player and pivots
	if player:
		shoulder_pivot.get_parent().remove_child(shoulder_pivot)
		butt_pivot.get_parent().remove_child(butt_pivot)
		shoulder_pivot.visible = false
		butt_pivot.visible = false
		player.queue_free()
		OrbitCamera.remove_configuration(camera_configuration)

	# Wait for mods to be ready
	await _wait_for_mods_ready()
	_on_change_player_routine()

func _wait_for_mods_ready() -> void:
	while not mod_manager_ready:
		await get_tree().process_frame

func _on_change_player_routine(_new_value: int = -1) -> void:
	if not player_prefab_database.has(player_setting):
		return

	var prefab: PackedScene = player_prefab_database[player_setting]
	if prefab == null:
		return

	# Spawn player
	player = prefab.instantiate()
	player.position = global_position
	player.rotation = global_rotation
	add_child(player)

	_handle_player_spawn(player)

func _handle_player_spawn(player_node: Node3D) -> void:
	var character_descriptor = player_node.get_node_or_null("CharacterDescriptor")
	if character_descriptor == null:
		character_descriptor = player_node.find_child("CharacterDescriptor", true, false)
	if character_descriptor == null:
		push_error("CharacterDescriptor not found on player")
		return

	# In Unity, this was a signal; we call directly for simplicity
	_handle_character_finished_loading(player_node, character_descriptor)

func _handle_character_finished_loading(player_node: Node3D, character_descriptor) -> void:
	# Add PlayerKoboldLoader component (simplified)
	player_node.add_child(PlayerKoboldLoader.new())

	# Set up shoulder pivot
	shoulder_pivot.set_info(Vector2(0.666, 0.666), 2.0)
	var display_animator = character_descriptor.get_display_animator()
	shoulder_pivot.initialize(display_animator, "Head", 1.0)

	# Set up butt pivot
	butt_pivot.set_info(Vector2(0.666, 0.333), 2.0)
	butt_pivot.initialize(display_animator, "Hips", 1.0)

	shoulder_pivot.visible = true
	butt_pivot.visible = true

	# Add LookAtCursor component
	display_animator.add_child(LookAtCursor.new())

	# Add camera configuration
	OrbitCamera.add_configuration(camera_configuration)

# Simplified helper classes
class CustomCameraBlend:
	var shoulder_pivot: Node3D
	var butt_pivot: Node3D
	var blend: float

	func set_pivots(shoulder: Node3D, butt: Node3D, blend_val: float) -> void:
		shoulder_pivot = shoulder
		butt_pivot = butt
		blend = blend_val

class CustomKoboldLoader extends Node:
	pass

class LookAtCursor extends Node:
	pass

