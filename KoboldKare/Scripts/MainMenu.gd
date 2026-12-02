extends Node

# MainMenu.gd - Ported from Unity C# script
# Handles UI tab switching and pause input.

class_name MainMenu

# Static instance for global access
static var _instance: MainMenu = null
static var instance: MainMenu = null

# Exported UI tab references (assign in editor)
@export var multiplayer_tab: Node
@export var options_tab: Node
@export var main_view_tab: Node
@export var credits_tab: Node
@export var map_select: Node
@export var modding_tab: Node
@export var save_tab: Node
@export var equipment_tab: Node
@export var chat_tab: Node
@export var loading_menu: Node

# Enum for menu modes
enum MainMenuMode {
	NONE,
	MAIN_MENU,
	OPTIONS,
	MAP_SELECT,
	MULTIPLAYER,
	CREDITS,
	SAVE_LOAD,
	LOADING,
	EQUIPMENT,
	CHAT,
	MODDING,
	JOINING_SERVER
}

var current_mode: int = MainMenuMode.NONE

## Emitted by show_menu; the menu host (MainMenuBootstrap) listens to rebuild
## e.g. the map-select list when that tab opens.
signal mode_changed(mode: int)

## Unity pairs a separate ResumeButton component (visible only when
## GameManager.InLevel) with the main view; the port keeps the same contract
## via this reference, refreshed on every show_menu.
@export var resume_button: Node

func _ready():
	# Singleton pattern: if another instance exists, destroy this one
	if _instance != null and _instance != self:
		queue_free()
		return
	_instance = self
	instance = self
	current_mode = MainMenuMode.MAIN_MENU

func _exit_tree():
	# Reset static instance when node is removed
	if _instance == self:
		_instance = null

func _input(event: InputEvent) -> void:
	# Handle pause/back button (e.g., Esc)
	if event.is_action_pressed("ui_cancel"):
		_on_back_button()

func _on_back_button() -> void:
	if current_mode == MainMenuMode.LOADING:
		return
	
	if current_mode == MainMenuMode.NONE:
		show_menu(MainMenuMode.MAIN_MENU)
		# If in level and offline (single-player), pause the game
		if GameManager.in_level():
			Pauser.set_paused(true)
	elif current_mode == MainMenuMode.MAIN_MENU and GameManager.in_level():
		show_menu(MainMenuMode.NONE)
		Pauser.set_paused(false)

static func get_current_mode() -> int:
	return _instance.current_mode if _instance != null else MainMenuMode.NONE

static func show_menu_static(mode: int) -> void:
	if _instance != null:
		_instance.show_menu(mode)

func get_single_instance() -> MainMenu:
	return _instance

func show_menu(mode: int) -> void:
	# Hide all tabs
	multiplayer_tab.visible = false
	options_tab.visible = false
	main_view_tab.visible = false
	credits_tab.visible = false
	map_select.visible = false
	modding_tab.visible = false
	save_tab.visible = false
	chat_tab.visible = false
	loading_menu.visible = false
	equipment_tab.visible = false
	
	# Clear popups if a popup handler exists
	if PopupHandler.instance != null:
		PopupHandler.instance.clear_all_popups()
	
	# Show the requested tab
	match mode:
		MainMenuMode.MAIN_MENU:
			main_view_tab.visible = true
		MainMenuMode.MULTIPLAYER:
			multiplayer_tab.visible = true
		MainMenuMode.CREDITS:
			credits_tab.visible = true
		MainMenuMode.MAP_SELECT:
			map_select.visible = true
		MainMenuMode.OPTIONS:
			options_tab.visible = true
		MainMenuMode.SAVE_LOAD:
			save_tab.visible = true
		MainMenuMode.LOADING:
			loading_menu.visible = true
		MainMenuMode.EQUIPMENT:
			equipment_tab.visible = true
		MainMenuMode.CHAT:
			chat_tab.visible = true
		MainMenuMode.MODDING:
			modding_tab.visible = true
		MainMenuMode.JOINING_SERVER:
			loading_menu.visible = true
	
	# Cursor visibility
	if mode != MainMenuMode.NONE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Unity ResumeButton: visible only when in level.
	if resume_button != null:
		resume_button.visible = GameManager.in_level()

	current_mode = mode
	mode_changed.emit(mode)
