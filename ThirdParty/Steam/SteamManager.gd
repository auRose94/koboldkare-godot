# SteamManager.gd
# Simplified SteamManager for Godot 4 (single-player, no Steam integration).
# This script is a placeholder that maintains a singleton pattern and can be
# extended later if Steam support is added via a plugin like GodotSteam.

extends Node
class_name SteamManager

# Singleton instance
static var _instance: SteamManager

# Initialization flag
var _initialized: bool = false

# Public static accessor
static func get_instance() -> SteamManager:
	return _instance

# Returns true if Steam is initialized (always false in this simplified version)
static func is_initialized() -> bool:
	return _instance != null and _instance._initialized

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Set the singleton instance
	if _instance != null:
		# Only one instance allowed
		queue_free()
		return
	_instance = self
	# Initialize Steam (placeholder). In a full implementation this would
	# call the Steam API's Init method via a GodotSteam plugin.
	# Here we simply mark the manager as initialized.
	_initialized = true

# Called when the node is about to leave the scene tree.
func _exit_tree() -> void:
	if _instance == self:
		_instance = null

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	# In a real implementation, you would run Steam callbacks here.
	pass