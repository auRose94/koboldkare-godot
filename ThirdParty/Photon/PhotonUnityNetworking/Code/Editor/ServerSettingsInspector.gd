# server_settings.gd
# Ported from Unity's ServerSettingsInspector.cs (Photon PUN) to Godot 4 GDScript.
# Simplified for single-player: network layer omitted, kept as configuration resource.

extends Resource

## Server/Cloud settings (simplified)
@export var app_id_realtime: String = ""
@export var app_id_chat: String = ""
@export var app_id_voice: String = ""
@export var app_version: String = "1.0"
@export var use_name_server: bool = true
@export var fixed_region: String = ""
@export var server: String = ""
@export var port: int = 0
@export var proxy_server: String = ""
@export var protocol: int = 0  # 0=UDP, 1=TCP, etc.
@export var enable_protocol_fallback: bool = true
@export var enable_lobby_statistics: bool = false
@export var network_logging: int = 1  # 0=Off, 1=Error, 2=Info, 3=Full
@export var pun_logging: int = 1
@export var enable_support_logger: bool = false
@export var run_in_background: bool = true
@export var start_in_offline_mode: bool = false
@export var dev_region: String = ""

## List of RPC method names (simplified)
@export var rpc_list: Array[String] = []

## Best region preference (simplified)
var best_region_preference: String = "n/a"

func _init() -> void:
	# Initialize default RPC list (empty for now)
	pass

## Compute a hash of the RPC list (similar to Unity's RpcListHashCode)
func rpc_list_hash_code() -> int:
	var hash_code: int = rpc_list.size() + 1
	for s in rpc_list:
		var h1: int = s.hash()
		hash_code = ((h1 << 5) + h1) ^ hash_code
	return hash_code

## Reset best region code (placeholder for actual network logic)
static func reset_best_region_code_in_preferences() -> void:
	# Reset stored best region code preference (mirrors PhotonNetwork.ResetBestRegionCodeInPreferences)
	var cfg := ConfigFile.new()
	var err := cfg.load("user://photon_prefs.cfg")
	if err == OK:
		if cfg.has_section_key("Photon", "BestRegionCode"):
			cfg.erase_section_key("Photon", "BestRegionCode")
			cfg.save("user://photon_prefs.cfg")

## Get the best region preference as a formatted string
func get_best_region_preference() -> String:
	if best_region_preference.is_empty():
		return "n/a"
	return best_region_preference

## Update the best region preference (called when network info changes)
func update_best_region_preference(new_pref: String) -> void:
	best_region_preference = new_pref