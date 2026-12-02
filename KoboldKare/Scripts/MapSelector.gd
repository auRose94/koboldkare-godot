extends Control

class_name MapSelector

# UI elements (set in the editor)
@export var other_views: Array[Node] = []
@export var map_select_view: Node
@export var name_field: LineEdit
@export var player_count_slider: Slider
@export var private_room: CheckBox
@export var map_select_ui: Control
@export var multiplayer_ui: Array[Node] = []

# Internal state
static var _instance : MapSelector = null
var _other_view_memory : Array[bool] = []
var _busy : bool = false
var _current_handle : MapSelectHandle = null
var _current_multiplayer : bool = false

func _ready() -> void:
	# Singleton pattern
	if _instance != null and _instance != self:
		queue_free()
		return
	_instance = self
	_other_view_memory.resize(other_views.size())
	for i in range(other_views.size()):
		_other_view_memory[i] = other_views[i].visible

# Result structure
class MapSelectResults:
	var multiplayer : bool = false
	var player_count : int = 0
	var private_room : bool = false
	var room_name : String = ""
	var playable_map : Variant = null

# Handle for async selection
class MapSelectHandle extends RefCounted:
	signal finished(cancelled: bool, results: MapSelectResults)

	var is_done : bool = false
	var cancelled : bool = false
	var result : MapSelectResults = null

	func invoke(p_cancelled: bool, p_results: MapSelectResults) -> void:
		cancelled = p_cancelled
		result = p_results
		is_done = true
		emit_signal("finished", cancelled, result)

# Static method to prompt for map selection
static func prompt_for_map_select(multiplayer: bool) -> MapSelectHandle:
	if _instance == null:
		push_error("MapSelector instance not initialized")
		return null

	var handle : MapSelectHandle = MapSelectHandle.new()
	if _instance._current_handle != null:
		_instance._current_handle.invoke(true, null)
		_instance._current_handle = null

	_instance._current_handle = handle
	_instance._current_multiplayer = multiplayer

	for obj in _instance.multiplayer_ui:
		obj.visible = multiplayer

	# Assume MainMenu is another singleton with ShowMenuStatic method
	if Engine.has_singleton("MainMenu"):
		var main_menu = Engine.get_singleton("MainMenu")
		main_menu.show_menu_static(main_menu.MAIN_MENU_MODE_MAP_SELECT)

	return handle

func cancel() -> void:
	if _current_handle != null:
		_current_handle.invoke(true, null)
		_current_handle = null

static func static_confirm() -> void:
	if _instance != null:
		_instance.confirm()

func confirm() -> void:
	if _current_handle == null:
		return

	var results := MapSelectResults.new()
	results.playable_map = map_select_ui.get_selected_map() if map_select_ui.has_method("get_selected_map") else null
	results.multiplayer = _current_multiplayer
	results.player_count = int(round(player_count_slider.value))
	results.private_room = private_room.button_pressed
	results.room_name = name_field.text

	_current_handle.invoke(false, results)
	_current_handle = null