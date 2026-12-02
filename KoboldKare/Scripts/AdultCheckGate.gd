extends Node
class_name AdultCheckGate
## Boot age-gate port: MainMenu.unity's "Canvas - 18Check".
##
## The layout is the generated export res://ui/Canvas___18Check.tscn (pipeline
## output — it is wired here at runtime, never hand-edited). The Unity classes
## involved and how this port covers them:
##   * AdultCheckShower — _apply_adult_check_shower(): hide the canvas when
##     should_show.value == 0, then always set it to 0.
##   * ShowOnceUI — static _has_shown_this_run: the canvas shows at most once
##     per app run.
##   * ShouldShowWarning (ScriptableFloat, starting 1/max 1/min 0) — resets to 1
##     on every app launch in Unity too (ScriptableObjects do not persist), so
##     the gate shows once per run, not once per install.
##   * QuitFrom18Check — attached to the Back button; exits via GameManager.
##   * ButtonMouseOver — attached to both buttons (hover scale + UI SFX).
##   * StealFocus — child node on the Play button; grabs focus 0.1 s in.
##
## Exporter-debt note: the generated file contains the canvas TWICE
## (Canvas___18Check, Canvas___18Check_2); the duplicate CanvasLayer is dropped
## here and the first is pinned to layer 3 (Unity sortingOrder 3, above the
## popup canvas at 2). The real fix belongs in UiExporter.

signal gate_passed

# Lazy loads: const preloads would make the EDITOR load the whole UI scene set
# whenever it merely parses this script (opening MainMenu.tscn locked Rose's
# editor up). Nothing here runs in the editor; load at runtime instead.

static var _has_shown_this_run: bool = false

@export var should_show: ScriptableFloat

var play_button: Button = null
var back_button: Button = null
var _canvas_root: Node = null
var _canvas_layer: CanvasLayer = null
var _mouse_over_script: Script = null
var _steal_focus_script: Script = null
var _quit_script: Script = null


func _ready() -> void:
	var canvas_scene: PackedScene = load("res://ui/Canvas___18Check.tscn")
	_mouse_over_script = load("res://KoboldKare/Scripts/ButtonMouseOver.gd")
	_steal_focus_script = load("res://KoboldKare/Scripts/Utility/StealFocus.gd")
	_quit_script = load("res://KoboldKare/Scripts/Utility/QuitFrom18Check.gd")
	if should_show == null:
		should_show = load("res://resources/scriptableobjects/should_show_warning.tres")
	_canvas_root = canvas_scene.instantiate()
	_dedupe_export_duplicates()
	_wire_buttons()
	add_child(_canvas_root)
	_apply_adult_check_shower()


## Unity has ONE "Canvas - 18Check"; the export emits the canvas twice. Keep the
## first CanvasLayer (pinned to Unity's sortingOrder 3), free the duplicates.
## Freeing immediately (not queue_free) so later lookups see a clean tree.
func _dedupe_export_duplicates() -> void:
	for child in _canvas_root.get_children():
		if child is CanvasLayer:
			if _canvas_layer == null:
				_canvas_layer = child
				_canvas_layer.layer = 3
			else:
				_canvas_root.remove_child(child)
				child.free()


func _wire_buttons() -> void:
	var buttons := _canvas_root.find_children("Button___*", "Button", true, false)
	for button in buttons:
		if button.name.begins_with("Button___Play"):
			play_button = button
		elif button.name.begins_with("Button___Back"):
			back_button = button
	if play_button == null or back_button == null:
		push_error("AdultCheckGate: exported 18Check buttons not found")
		return
	# Unity: ButtonMouseOver lives on the same GameObject as the Button.
	play_button.set_script(_mouse_over_script)
	back_button.set_script(_mouse_over_script)
	# Unity: StealFocus sits on the Play button; in Godot it is a child node.
	var steal_focus := Node.new()
	steal_focus.name = "StealFocus"
	steal_focus.set_script(_steal_focus_script)
	play_button.add_child(steal_focus)
	# Unity: QuitFrom18Check sits on the Back button, onClick -> Quit().
	var quit_check := Node.new()
	quit_check.name = "QuitFrom18Check"
	quit_check.set_script(_quit_script)
	back_button.add_child(quit_check)
	play_button.pressed.connect(_dismiss)
	back_button.pressed.connect(quit_check.quit)


## AdultCheckShower.Start(): hide when the flag is already 0; then consume it.
## (The exported scene root is a plain Node — visibility lives on the CanvasLayer.)
func _apply_adult_check_shower() -> void:
	var show_gate := should_show.value != 0.0 and not _has_shown_this_run
	if _canvas_layer != null:
		_canvas_layer.visible = show_gate
	if show_gate:
		_has_shown_this_run = true
	should_show.set_value(0.0)


## Play click: dismiss the overlay and reveal the menu behind it.
func _dismiss() -> void:
	if _canvas_layer != null:
		_canvas_layer.visible = false
		_has_shown_this_run = true
	gate_passed.emit()


## Used by the headless gate; also lets a fresh menu re-show nothing mid-run.
static func reset_for_tests() -> void:
	_has_shown_this_run = false
