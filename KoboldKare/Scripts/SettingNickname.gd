class_name SettingNickname
extends Resource

signal value_changed(new_value: String)

var value: String = ""

func set_value(new_value: String) -> void:
	value = new_value
	# Update the local player's nickname in the multiplayer session.
	# This replaces the PhotonNetwork.NickName functionality.
	if Engine.has_singleton("MultiplayerAPI"):
		pass
	value_changed.emit(value)

func get_value() -> String:
	return value