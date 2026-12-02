extends Node
# NOTE: no `class_name GameManager` here — it would hide the same-named autoload
# singleton (hard parse error, same constraint as MapLoader). Self-references below
# therefore stay untyped; consumers use the `GameManager` autoload at runtime.

# GameManager — ported from Unity GameManager.cs to Godot 4.
# Static service locator: hit masks, prefab databases, audio spawning,
# and a lightweight input-action proxy in place of Unity's PlayerControls.

static var instance = null

const GAME_PATH := "res://MainMenu.tscn"
const sound_effect_group: String = "SoundEffects"

# Collision layer masks (Godot uses bitmasks instead of Unity LayerMasks).
@export var precision_grab_mask: int = 1
@export var walkable_ground_mask: int = 1
@export var water_spray_hit_mask: int = 1
@export var plant_hit_mask: int = 1
@export var decal_hit_mask: int = 1
@export var usable_hit_mask: int = 1

static var _in_level: bool = false
static var _player_database: PrefabDatabase = null
static var _penis_database: PrefabDatabase = null
static var _audio_bus: AudioBusLayout = null
static var _active: bool = true

static func get_instance():
	return instance

static func in_level() -> bool:
	return _in_level

static func set_in_level(value: bool) -> void:
	_in_level = value

static func is_in_level() -> bool:
	return in_level()

# Two separate prefab databases in the original (penis + player species).
static func get_penis_database() -> PrefabDatabase:
	if _penis_database == null:
		_penis_database = PrefabDatabase.new()
	return _penis_database

static func get_player_database() -> PrefabDatabase:
	if _player_database == null:
		_player_database = PrefabDatabase.new()
	return _player_database

# Unity's PlayerControls maps to Godot's InputMap: call sites use the static
# `Input` class directly (e.g. Input.is_action_pressed("grab")).

static func set_controls_active(active: bool) -> void:
	_active = active

static func get_controls_active() -> bool:
	return _active

# Spawn a one-shot audio clip at a world position (C# SpawnAudioClipInWorld).
static func spawn_audio_clip(clip, position: Vector3, volume: float = 1.0, group: String = sound_effect_group) -> AudioStreamPlayer3D:
	return _spawn_world_audio(clip, position, volume)

# C# overload: SpawnAudioClipInWorld(AudioPack, Vector3).
static func spawn_audio_clip_in_world(pack, position: Vector3) -> AudioStreamPlayer3D:
	if pack != null and pack.has_method("get_clip"):
		return _spawn_world_audio(pack.get_clip(), position, 1.0)
	return _spawn_world_audio(pack, position, 1.0)

static func _spawn_world_audio(stream, position: Vector3, volume: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.position = position
	player.volume_db = linear_to_db(clampf(volume, 0.0001, 1.0))
	var root := _find_audio_root()
	if root != null:
		root.add_child(player)
	else:
		push_warning("GameManager: no scene root available for audio spawn.")
		return null
	player.play()
	return player

static func _find_audio_root() -> Node:
	var tree := Engine.get_main_loop()
	if tree is SceneTree:
		return (tree as SceneTree).root
	return null

# Unity GameManager.PlayUISFX(ButtonMouseOver source, EventType): plays the
# hover/click UI AudioPack at the source button. UI AudioPack assets are not
# ported yet, so this is a silent stub with the same call signature.
func play_ui_sfx(_source: Node, _event_type: int) -> void:
	pass

static func set_lit_shader_mode(_mode: int) -> void:
	pass

static func get_lit_shader_mode() -> int:
	return 0

static func quit_game() -> void:
	var tree := Engine.get_main_loop()
	if tree is SceneTree:
		(tree as SceneTree).quit()

# Unity GameManager.QuitToMenu(): leave the level and reload the boot menu
# (GAME_PATH, the same scene Unity's QuitButton routes to when InLevel).
static func quit_to_menu() -> void:
	set_in_level(false)
	var tree := Engine.get_main_loop()
	if tree is SceneTree:
		(tree as SceneTree).change_scene_to_file(GAME_PATH)

func _ready() -> void:
	instance = self
