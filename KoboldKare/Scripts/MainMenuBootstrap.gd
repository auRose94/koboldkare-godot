extends Control
## Boot menu host (port layer). The generated export res://ui/Canvas___MasterCanvas.tscn
## is instantiated and wired here at runtime — generated files are never hand-edited.
##
## Unity ground truth being mirrored:
##   * MasterCanvas (on the GameManager prefab, DontDestroyOnLoad) hosts every
##     tab: MainMenu, Multiplayer, Modding, Options(+sub views), Credits,
##     SavePanel, MapSelect, EquipmentPanel, ChatPanel, LoadingPanel.
##   * MainMenu.cs is the mode machine; the pause menu IS the main menu shown
##     in-level, with Resume visible only when GameManager.InLevel.
##   * PlayButton opens map select; clicking a map twice confirms it
##     (MapSelectUI.cs). QuitButton routes to QuitToMenu when in level.
##   * The 18+ gate (Canvas - 18Check) overlays the menu at boot.

const MASTER_CANVAS_SCENE := preload("res://ui/Canvas___MasterCanvas.tscn")
const MainMenuScript := preload("res://KoboldKare/Scripts/MainMenu.gd")
const MouseOverScript := preload("res://KoboldKare/Scripts/ButtonMouseOver.gd")
const AdultCheckGateScript := preload("res://KoboldKare/Scripts/AdultCheckGate.gd")
const PopUpSpawnerScript := preload("res://KoboldKare/Scripts/PopUpSpawner.gd")

# MainMenu.MainMenuMode values (duplicated as constants to avoid load-order
# coupling; MainMenu.gd owns the canonical enum).
const MODE_NONE := 0
const MODE_MAIN_MENU := 1
const MODE_OPTIONS := 2
const MODE_MAP_SELECT := 3
const MODE_MULTIPLAYER := 4
const MODE_CREDITS := 5
const MODE_SAVE_LOAD := 6
const MODE_LOADING := 7
const MODE_EQUIPMENT := 8
const MODE_CHAT := 9
const MODE_MODDING := 10

const MAP_BUTTON_HEIGHT := 44.0

var menu = null   # MainMenu.gd instance (untyped: the script attaches to a
				  # Control at runtime; Control and MainMenu are sibling types)
var _canvas_layer: CanvasLayer = null
var _master_view: Control = null
var _map_content: Control = null
var _selected_map_key: String = ""
var _selected_button: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # menu runs while the world is paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Everything below instantiates and wires the export OUTSIDE the tree: a
	# script attached after a node enters the tree never gets _ready.
	var root := _instantiate_canvas()
	add_child(root)
	add_child(AdultCheckGateScript.new())   # Unity: 18Check overlays the menu (order 3)
	if menu != null:
		menu.show_menu(MODE_MAIN_MENU)
	# Spawn welcome popups AFTER show_menu: MainMenu.ShowMenu calls
	# PopupHandler.ClearAllPopups (Unity parity), which would kill a popup
	# spawned before it — that is why the welcome notice was being skipped.
	add_child(PopUpSpawnerScript.new())     # Unity: PopUpSpawner in MainMenu.unity
	# Unity ShowMainMenu forces the menu open + unpaused on scene entry.
	Pauser.set_paused(false)
	var ml := get_node_or_null("/root/MapLoader")
	if ml != null and ml.has_signal("map_completed"):
		ml.map_completed.connect(_on_map_completed)


func _on_map_completed(_map_name: String) -> void:
	# Entering the level hides the menu (Unity: MainMenu mode None).
	if menu != null:
		menu.show_menu(MODE_NONE)


## Instantiate the export, drop duplicate CanvasLayers (UiExporter used to emit
## the same canvas several times; the regenerated export has one), keep refs.
func _instantiate_canvas() -> Node:
	var root := MASTER_CANVAS_SCENE.instantiate()
	for child in root.get_children():
		if child is CanvasLayer:
			if _canvas_layer == null:
				_canvas_layer = child
				_canvas_layer.layer = 0   # Unity MasterCanvas default sorting order
			else:
				root.remove_child(child)
				child.free()
	if _canvas_layer == null:
		push_error("MainMenuBootstrap: no CanvasLayer in MasterCanvas export")
		return root
	_master_view = _canvas_layer.find_child("View___MasterView", true, false) as Control
	if _master_view == null:
		push_error("MainMenuBootstrap: View___MasterView not found")
		return root
	_map_content = _canvas_layer.get_node_or_null(
		"Canvas___MasterCanvas/View___MasterView/View___MapSelect/Body/Scroll_View/Viewport/Content") as Control
	_attach_menu_machine()
	_wire_main_buttons()
	_wire_tab_backs()
	_wire_options_switcher()
	# Exported UI wrappers default to mouse_filter STOP, which wall the mouse
	# off from the world; interactives (buttons/sliders/scroll) stay clickable.
	UIInputPassthrough.sweep(_canvas_layer)
	return root


## Attach the ported MainMenu.cs mode machine and resolve its tab references
## (the exported scene cannot carry script-export assignments).
func _attach_menu_machine() -> void:
	if _master_view == null:
		return
	var holder := _master_view.get_parent() as Control
	if holder == null:
		return
	holder.set_script(MainMenuScript)
	menu = holder
	if menu == null:
		push_error("MainMenuBootstrap: MainMenu script did not attach")
		return
	var tabs := {
		"main_view_tab": "View___MainMenu",
		"multiplayer_tab": "View___MultiplayerTab",
		"modding_tab": "View___Modding",
		"options_tab": "View___Options",
		"credits_tab": "View___Credits",
		"save_tab": "View___SavePanel",
		"map_select": "View___MapSelect",
		"equipment_tab": "View___EquipmentPanel",
		"chat_tab": "View___ChatPanel",
		"loading_menu": "View___LoadingPanel",
	}
	for prop in tabs.keys():
		var node := _master_view.get_node_or_null(str(tabs[prop])) as Node
		if node == null:
			push_error("MainMenuBootstrap: missing tab %s" % tabs[prop])
		menu.set(prop, node)
	menu.resume_button = _main_view_button("Button___Resume")
	menu.mode_changed.connect(_on_mode_changed)
	# Unity MapSelectBody carries its own confirm Play button next to the list.
	var confirm_play := _find_exact(_master_view.get_node_or_null("View___MapSelect"), "Button___Play") as Button
	if confirm_play != null:
		_hook_button(confirm_play)
		confirm_play.pressed.connect(func() -> void:
			if _selected_map_key != "":
				_confirm_map(_selected_map_key))
	# Unity MapSelectBody carries its own confirm Play button next to the list.
	var map_select_tab := _master_view.get_node_or_null("View___MapSelect") as Node
	if map_select_tab != null:
		var confirm := _find_exact(map_select_tab, "Button___Play") as Button
		if confirm != null:
			_hook_button(confirm)
			confirm.pressed.connect(func() -> void:
				if _selected_map_key != "":
					_confirm_map(_selected_map_key))


func _main_view_button(name: String) -> Button:
	return _find_exact(_master_view.get_node_or_null("View___MainMenu"), name) as Button


## Exact-name recursive lookup — exported UI nests controls (Panels/Headers),
## so direct child paths are unreliable.
func _find_exact(root: Node, name: String) -> Node:
	if root == null:
		return null
	for child in root.find_children(name, "", true, false):
		if child.name == StringName(name):
			return child
	return null


## Attach ButtonMouseOver (hover scale + UI sfx) like Unity buttons carry it.
func _hook_button(button: Button) -> void:
	if button == null:
		return
	button.set_script(MouseOverScript)


func _wire_main_buttons() -> void:
	_hook_button(_main_view_button("Button___Resume"))
	_hook_button(_main_view_button("Button___Play"))
	_hook_button(_main_view_button("Button___Save_Load"))
	_hook_button(_main_view_button("Button___Multiplayer"))
	_hook_button(_main_view_button("Button___Options"))
	_hook_button(_main_view_button("Button___Mods"))
	_hook_button(_main_view_button("Button___Credits"))
	_hook_button(_main_view_button("Button___Quit"))
	var resume := _main_view_button("Button___Resume")
	if resume != null:
		resume.pressed.connect(_on_resume_pressed)
	var play := _main_view_button("Button___Play")
	if play != null:
		play.pressed.connect(func() -> void: menu.show_menu(MODE_MAP_SELECT))
	var save := _main_view_button("Button___Save_Load")
	if save != null:
		save.pressed.connect(func() -> void: menu.show_menu(MODE_SAVE_LOAD))
	var multiplayer := _main_view_button("Button___Multiplayer")
	if multiplayer != null:
		multiplayer.pressed.connect(func() -> void: menu.show_menu(MODE_MULTIPLAYER))
	var options := _main_view_button("Button___Options")
	if options != null:
		options.pressed.connect(func() -> void: menu.show_menu(MODE_OPTIONS))
	var mods := _main_view_button("Button___Mods")
	if mods != null:
		mods.pressed.connect(func() -> void: menu.show_menu(MODE_MODDING))
	var credits := _main_view_button("Button___Credits")
	if credits != null:
		credits.pressed.connect(func() -> void: menu.show_menu(MODE_CREDITS))
	var quit := _main_view_button("Button___Quit")
	if quit != null:
		# Unity QuitButton: QuitToMenu in level, Quit otherwise.
		quit.pressed.connect(_on_quit_pressed)


func _wire_tab_backs() -> void:
	for tab_name in ["View___MultiplayerTab", "View___MapSelect", "View___Modding", "View___Options",
			"View___SavePanel", "View___Credits", "View___EquipmentPanel", "View___ChatPanel"]:
		var tab := _master_view.get_node_or_null(tab_name) as Node
		if tab == null:
			continue
		for back in tab.find_children("Button___*", "Button", true, false):
			if back.name.begins_with("Button___Back"):
				_hook_button(back)
				back.pressed.connect(func() -> void: menu.show_menu(MODE_MAIN_MENU))
				break


## Options sub-view switching (Unity: View - Graphics/Audio/Controls/etc. tabs).
func _wire_options_switcher() -> void:
	var options_tab := _master_view.get_node_or_null("View___Options") as Node
	if options_tab == null:
		return
	for sub_name in ["Gameplay", "Controls", "Audio", "Graphics", "Analytics", "Multiplayer"]:
		var button := _find_exact(options_tab, "Button___" + sub_name) as Button
		var view := _find_exact(options_tab, "View___" + sub_name) as Control
		if button == null or view == null:
			continue
		_hook_button(button)
		button.pressed.connect(_make_options_sub_shower(view))
		view.visible = false
	var gameplay := _find_exact(options_tab, "View___Gameplay") as Control
	if gameplay != null:
		gameplay.visible = true   # Unity lands on the first options sub-view


func _make_options_sub_shower(view: Control) -> Callable:
	return func() -> void:
		if _master_view == null:
			return
		var options_tab := _master_view.get_node_or_null("View___Options") as Node
		if options_tab == null:
			return
		for sub_name in ["Gameplay", "Controls", "Audio", "Graphics", "Analytics", "Multiplayer"]:
			var sub := _find_exact(options_tab, "View___" + sub_name) as Control
			if sub != null:
				sub.visible = sub == view


func _on_resume_pressed() -> void:
	# Unity ResumeButton: ShowMenuStatic(None) + SetPaused(false).
	menu.show_menu(MODE_NONE)
	Pauser.set_paused(false)


func _on_quit_pressed() -> void:
	if GameManager.in_level():
		GameManager.quit_to_menu()
	else:
		GameManager.quit_game()


func _on_mode_changed(mode: int) -> void:
	if mode == MODE_MAP_SELECT:
		_rebuild_map_list()


## Map select list (Unity MapSelectUI spawns a panel per playable map; clicking
## the same map twice confirms). Previews/descriptions need the map preview
## assets and are deferred — tonight's list is title buttons, faithful flow.
func _rebuild_map_list() -> void:
	if _map_content == null:
		return
	for child in _map_content.get_children():
		child.queue_free()
	_selected_map_key = ""
	_selected_button = null
	var index := 0
	for map in _available_maps():
		if not bool(map.get("available", false)):
			continue
		var key := str(map.get("key", ""))
		var title := str(map.get("title", key))
		var button := Button.new()
		button.text = title
		button.flat = true
		button.anchor_left = 0.0
		button.anchor_right = 1.0
		button.offset_top = index * MAP_BUTTON_HEIGHT
		button.offset_bottom = (index + 1) * MAP_BUTTON_HEIGHT
		button.set_script(MouseOverScript)
		button.pressed.connect(_make_map_button_handler(key, button))
		_map_content.add_child(button)
		index += 1


func _make_map_button_handler(key: String, button: Button) -> Callable:
	return func() -> void:
		if _selected_map_key == key:
			_confirm_map(key)
		else:
			_selected_map_key = key
			_selected_button = button


## Unity PlayButton path: NetworkManager.SetSelectedMap + StartSinglePlayer;
## offline single-player here routes through MapLoader.
func _confirm_map(key: String) -> void:
	if menu != null:
		menu.show_menu(MODE_LOADING)
	GameManager.set_in_level(true)
	var ml := get_node_or_null("/root/MapLoader")
	if ml != null and ml.has_method("load_map"):
		ml.load_map(key)
	else:
		push_error("MainMenuBootstrap: MapLoader not available; cannot load map " + key)


func _available_maps() -> Array:
	var maps: Array = []
	var ml := get_node_or_null("/root/MapLoader")
	if ml != null and ml.has_method("available_maps"):
		maps = ml.available_maps()
	# The base game's default map is MainMap ("Kobold Farm") - list it first.
	maps.sort_custom(func(a, b) -> bool:
		var a_main := str(a.get("key", "")) == "MainMap"
		var b_main := str(b.get("key", "")) == "MainMap"
		if a_main != b_main:
			return a_main
		return str(a.get("title", "")) < str(b.get("title", "")))
	return maps
