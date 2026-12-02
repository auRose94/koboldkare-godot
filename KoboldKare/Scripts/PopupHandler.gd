extends Node
class_name PopupHandler
## Port of Unity PopupHandler: a named popup database (Unity: Addressables
## PopupInfo list; here: the exported ui/ popup scenes) plus a lazily-created
## "PopupCanvas" at sortingOrder 2 (below the 18Check gate at 3, above the
## MasterCanvas at 0). spawn_popup instantiates, wires the generated export
## (scripts/textures cannot ship inside generated files), applies solo
## semantics, and dims mainCanvasGroup while a popup is up.
##
## Export wiring convention (UiExporter output): the popup's text is
## Text__TMP_, its confirm/cancel buttons are Button___Okay / Button___Cancel.
## Mods may register extra popup scenes from res://mods and user://mods.

static var instance: PopupHandler

## Unity popupDatabase entries that ship with the game (exported ui scenes).
## Instance var (not const): mods may register extra popup scenes at runtime.
var popup_database := {
	"AlphaPopup": "res://ui/AlphaPopup.tscn",
	"ConfirmPopup": "res://ui/ConfirmPopup.tscn",
	"ConnectPopup": "res://ui/ConnectPopup.tscn",
	"DisconnectPopup": "res://ui/DisconnectPopup.tscn",
	"InappropriateName": "res://ui/InappropriateName.tscn",
	"FailedToLoad": "res://ui/FailedToLoad.tscn",
	"FailedToLoadMods": "res://ui/FailedToLoadMods.tscn",
	"CreateCustomGame": "res://ui/CreateCustomGame.tscn",
	"JoinPrivateGame": "res://ui/JoinPrivateGame.tscn",
	"SaveSlotInteract": "res://ui/SaveSlotInteract.tscn",
}

const PopupScript := preload("res://KoboldKare/Scripts/Popup.gd")

@export var main_canvas_group: Control  # dimmed while a popup is active

var popups: Array[Node] = []
var internal_canvas: CanvasLayer = null


func _ready() -> void:
	instance = self
	_register_mod_popups()


func _exit_tree() -> void:
	clear_all_popups()
	if internal_canvas != null:
		internal_canvas.queue_free()
		internal_canvas = null


## Extra popup scenes from mods (pcks loaded first, like Unity ModManager).
func _register_mod_popups() -> void:
	for mods_path in ["res://mods", "user://mods"]:
		if not DirAccess.dir_exists_absolute(mods_path):
			continue
		if mods_path.begins_with("user://"):
			_load_pck_files(mods_path)
		var dir := DirAccess.open(mods_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var file_name := dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.get_extension().to_lower() == "tscn":
				var full: String = mods_path.path_join(file_name)
				if ResourceLoader.exists(full):
					popup_database[file_name.get_basename()] = full
			file_name = dir.get_next()
		dir.list_dir_end()


func _load_pck_files(mods_path: String) -> void:
	var dir := DirAccess.open(mods_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.get_extension().to_lower() == "pck":
			ProjectSettings.load_resource_pack(mods_path.path_join(file_name))
		file_name = dir.get_next()
	dir.list_dir_end()


## Unity: canvas created lazily on first popup, sortingOrder 2.
func _ensure_internal_canvas() -> void:
	if internal_canvas != null:
		return
	internal_canvas = CanvasLayer.new()
	internal_canvas.name = "PopupCanvas"
	internal_canvas.layer = 2
	add_child(internal_canvas)


func popup_is_active() -> bool:
	return popups.size() > 0


func clear_all_popups() -> void:
	for popup in popups:
		if is_instance_valid(popup):
			popup.queue_free()
	popups.clear()
	_restore_main_canvas()


func clear_popup(popup: Node) -> void:
	if popup == null or not is_instance_valid(popup):
		return
	popups.erase(popup)
	popup.queue_free()
	if popups.is_empty():
		_restore_main_canvas()


func _restore_main_canvas() -> void:
	if main_canvas_group != null:
		main_canvas_group.mouse_filter = Control.MOUSE_FILTER_STOP
		main_canvas_group.modulate.a = 1.0


func _dim_main_canvas() -> void:
	if main_canvas_group != null:
		main_canvas_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main_canvas_group.modulate.a = 0.5


func spawn_popup(
	popup_name: String,
	solo: bool = true,
	title: String = "",
	description: String = "",
	icon: Texture2D = null
) -> Node:
	var path: String = popup_database.get(popup_name, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		push_error("PopupHandler: popup '%s' not found in database" % popup_name)
		return null
	var packed: PackedScene = load(path)
	if packed == null:
		push_error("PopupHandler: failed to load popup scene %s" % path)
		return null
	var popup_instance: Node = packed.instantiate()
	if popup_instance == null:
		push_error("PopupHandler: failed to instantiate popup %s" % popup_name)
		return null

	_wire_generated_popup(popup_instance)
	_ensure_internal_canvas()
	internal_canvas.add_child(popup_instance)

	if solo:
		for existing in popups:
			if is_instance_valid(existing):
				existing.queue_free()
		popups.clear()
	popups.append(popup_instance)
	popup_instance.set_content(title, description, icon)
	var ok_button: Button = popup_instance.get_okay_button()
	if ok_button != null:
		ok_button.pressed.connect(func() -> void: clear_popup(popup_instance))
		ok_button.grab_focus()
	var cancel_button: Button = popup_instance.get_cancel_button()
	if cancel_button != null:
		cancel_button.pressed.connect(func() -> void: clear_popup(popup_instance))
	_dim_main_canvas()
	return popup_instance


## Generated exports ship as pure layout; attach Popup.gd and resolve the
## conventional control names (see class comment).
func _wire_generated_popup(popup_instance: Node) -> void:
	if popup_instance.has_method("set_content"):
		return
	popup_instance.set_script(PopupScript)
	var canvas_layer := popup_instance.find_children("*", "CanvasLayer", true, false)
	if not canvas_layer.is_empty():
		(canvas_layer[0] as CanvasLayer).layer = 2
	for node in popup_instance.find_children("*", "Label", true, false):
		if node.name.begins_with("Text__TMP_"):
			popup_instance.description = node
			break
	if popup_instance.title == null:
		popup_instance.title = popup_instance.description
	for node in popup_instance.find_children("*", "Button", true, false):
		if node.name.begins_with("Button___Okay") or node.name.begins_with("Button___OK"):
			popup_instance.ok = node
		elif node.name.begins_with("Button___Cancel") or node.name.begins_with("Button___Back"):
			popup_instance.cancel = node
