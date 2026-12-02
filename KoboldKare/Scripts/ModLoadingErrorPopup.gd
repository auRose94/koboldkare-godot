extends Node

@export var failed_to_load_mods_description: String = "FailedModLoads"

func _ready():
	ModManager.instance.finished_loading.connect(_on_mod_finished_loading)

func _exit_tree():
	if ModManager.instance != null and ModManager.instance.finished_loading.is_connected(_on_mod_finished_loading):
		ModManager.instance.finished_loading.disconnect(_on_mod_finished_loading)

func _on_mod_finished_loading():
	var exception = ModManager.try_get_last_exception()
	if exception != null:
		print("GOT EXCEPTION ", exception)
		PopupHandler.instance.spawn_popup(failed_to_load_mods_description)
