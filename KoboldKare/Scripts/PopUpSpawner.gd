extends Node
class_name PopUpSpawner
## Port of the MainMenu PopUpSpawner: shows a list of popups when the menu
## opens, each once per app run (the same observable behavior as the Unity
## scene's popup list sitting behind the 18Check gate).
##
## Tonight's roster is the "free game" notice (AlphaPopup: "Welcome to
## KoboldKare! DRM-free... thank you for supporting the game").

const POPUPS_TO_SPAWN := ["AlphaPopup"]

static var _spawned_this_run: Array[String] = []


func _ready() -> void:
	var handler := get_node_or_null("/root/GameManager/PopupHandler")
	if handler == null:
		handler = PopupHandler.instance
	for popup_name in POPUPS_TO_SPAWN:
		if popup_name in _spawned_this_run:
			continue
		_spawned_this_run.append(popup_name)
		if handler != null and handler.has_method("spawn_popup"):
			handler.spawn_popup(popup_name)
		else:
			push_warning("PopUpSpawner: no PopupHandler available for " + popup_name)


## Test hook.
static func reset_for_tests() -> void:
	_spawned_this_run.clear()
