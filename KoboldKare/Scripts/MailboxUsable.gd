extends Area3D
## MailboxUsable - Godot 4 port
## Replaces Unity's MailboxUsable (extends GenericUsable)
## Handles mail waiting indicator, audio, animation, and interaction.
## Includes basic LAN multiplayer sync and folder-based mod loading hooks.

signal mail_state_changed(has_mail: bool)

@export var use_sprite: Texture2D
@export var mail_waiting: AudioStream
@export var animator: AnimationPlayer
@export var space_beam: Node3D

var mail_waiting_source: AudioStreamPlayer3D
var has_mail: bool = true
var _is_multiplayer_authority: bool = false

func _ready() -> void:
	# Setup audio source
	if mail_waiting_source == null:
		mail_waiting_source = AudioStreamPlayer3D.new()
		mail_waiting_source.stream = mail_waiting
		mail_waiting_source.max_distance = 12.0
		mail_waiting_source.unit_size = 1.0
		mail_waiting_source.attenuation_model = 1
		mail_waiting_source.bus = "Master"
		add_child(mail_waiting_source)
	
	# Show space beam initially
	if space_beam:
		space_beam.visible = true
	
	# Play mail waiting sound
	if mail_waiting:
		mail_waiting_source.stream = mail_waiting
		mail_waiting_source.play()
	
	# Connect to ObjectiveManager (assumed autoload)
	ObjectiveManager.instance.objective_swapped.connect(_on_objective_swapped)
	_on_objective_swapped(ObjectiveManager.instance.get_current_objective() if ObjectiveManager.instance != null else null)
	
	# Multiplayer setup
	_multiplayer_setup()

func _multiplayer_setup() -> void:
	# If this is a multiplayer game, sync has_mail state
	if multiplayer.is_server():
		_is_multiplayer_authority = true
		# Add MultiplayerSynchronizer to sync has_mail
		var sync = MultiplayerSynchronizer.new()
		sync.root_path = get_path()
		sync.replication_config = SceneReplicationConfig.new()
		add_child(sync)
		# Or use manual RPCs: see use() and _set_has_mail()

func _exit_tree() -> void:
	if ObjectiveManager.instance != null:
		ObjectiveManager.instance.objective_swapped.disconnect(_on_objective_swapped)

func _on_objective_swapped(obj) -> void:
	# obj is a DragonMailObjective or null
	if obj != null or not ObjectiveManager.has_mail():
		_set_has_mail(false)
		mail_waiting_source.stop()
		mail_waiting_source.enabled = false
		animator.set_bool("HasMail", false)
		animator.play("GetMail")
		if space_beam:
			space_beam.visible = false
	else:
		_set_has_mail(true)
		mail_waiting_source.enabled = true
		mail_waiting_source.play()
		animator.set_bool("HasMail", true)
		if space_beam:
			space_beam.visible = true

func _set_has_mail(value: bool) -> void:
	if has_mail != value:
		has_mail = value
		mail_state_changed.emit(has_mail)
		# Sync to network if needed
		if _is_multiplayer_authority:
			rpc("_sync_has_mail", has_mail)

@rpc("any_peer", "call_remote", "reliable")
func _sync_has_mail(value: bool) -> void:
	has_mail = value
	mail_state_changed.emit(has_mail)

func can_use(kobold) -> bool:
	return has_mail and ObjectiveManager.instance.get_current_objective() if ObjectiveManager.instance != null else null == null

func use() -> void:
	if not can_use(null):
		return
	# Base use (if needed)
	# super() is not used in GDScript; call parent method if exists
	# For now, just do the action
	_set_has_mail(false)
	ObjectiveManager.get_mail()
	mail_waiting_source.stop()
	animator.set_bool("HasMail", false)
	animator.play("GetMail")
	if space_beam:
		space_beam.visible = false

# ----------------------------------------------------------------------
# MODDING SUPPORT (folder-based, no external services)
# ----------------------------------------------------------------------
func _load_mod_resources() -> void:
	# Scans "mods/" directory for .pck or .scn/.gd resources
	var mods_dir = "user://mods/"
	if not DirAccess.dir_exists_absolute(mods_dir):
		return
	var dir = DirAccess.open(mods_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if dir.current_is_dir() == false:
			if file_name.ends_with(".pck"):
				var pack = load("res://" + file_name)  # Actually should use ProjectSettings.load_resource_pack
				ProjectSettings.load_resource_pack(mods_dir + file_name)
			elif file_name.ends_with(".scn") or file_name.ends_with(".tscn"):
				var scene = load(mods_dir + file_name)
				if scene is PackedScene:
					# Example: instantiate modded content
					pass
		file_name = dir.get_next()
	dir.list_dir_end()