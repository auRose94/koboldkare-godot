extends CanvasLayer
class_name GameplayHUD
## In-level HUD host (port layer). Instantiates the generated
## res://ui/Canvas___FPSView.tscn (stars, money, speedometer, interaction
## hints, cursor) and binds the ported display scripts to live sources.
## Unity shows the same HUD as part of the level's GameManager canvas group.
##
## Bound tonight: SpeedometerDisplay (player velocity), StarDisplayUI
## (ObjectiveManager stars), money label (a HUD-owned MoneyHolder).
## Deferred, noted in HANDOFF_UI_PORT.md: per-kobold energy bars (need the
## bar sprite from the HUD atlas + NPC kobold spawning), contextual input
## hint panels (PushPull/Rotate/Pin/Activate/Throw come from the Grabber).

const FPS_VIEW_SCENE := preload("res://ui/Canvas___FPSView.tscn")
const StarDisplayScript := preload("res://KoboldKare/Scripts/StarDisplayUI.gd")
const SpeedometerScript := preload("res://KoboldKare/Scripts/SpeedometerDisplay.gd")
const MoneyHolderScript := preload("res://KoboldKare/Scripts/MoneyHolder.gd")

var player: Node = null
var money_holder: Node = null
var _canvas_layer: CanvasLayer = null
var _star_text: Label = null
var _money_text: Label = null

func _ready() -> void:
	layer = 0
	var root := FPS_VIEW_SCENE.instantiate()
	for child in root.get_children():
		if child is CanvasLayer:
			if _canvas_layer == null:
				_canvas_layer = child
			else:
				root.remove_child(child)
				child.free()
	if _canvas_layer == null:
		push_error("GameplayHUD: no CanvasLayer in FPSView export")
		return
	# HUD panels must never eat mouse events (they would deaden mouse-look).
	UIInputPassthrough.sweep(_canvas_layer)
	_wire(_canvas_layer)
	add_child(root)


## Called by Main after the player exists; sets the live bindings.
func setup(target_player: Node) -> void:
	player = target_player
	var speedometer: Node = _canvas_layer.get_node_or_null("Canvas___FPSView/Speedometer")
	if speedometer != null and speedometer.has_method("set"):
		speedometer.set("body", player)


func _wire(canvas_layer: CanvasLayer) -> void:
	# --- stars (Unity StarDisplayUI listens on ObjectiveManager).
	var star_panel := canvas_layer.get_node_or_null(
		"Canvas___FPSView/RightPanel/StarPanel") as Control
	if star_panel != null:
		_star_text = star_panel.get_node_or_null("Text__TMP_") as Label
		star_panel.set_script(StarDisplayScript)
		star_panel.set("text", _star_text)

	# --- money (Unity binds to the player's MoneyHolder; the HUD owns one until
	# player-money flows are ported).
	var money_panel := canvas_layer.get_node_or_null(
		"Canvas___FPSView/LeftPanel/MoneyPanel") as Control
	if money_panel != null:
		_money_text = money_panel.get_node_or_null("Text__TMP_") as Label
	money_holder = MoneyHolderScript.new()
	money_holder.name = "MoneyHolder"
	add_child(money_holder)
	money_holder.money_changed.connect(_on_money_changed)
	_on_money_changed(money_holder.get_money())

	# --- speedometer labels (Unity SpeedometerDisplay).
	var speedo := canvas_layer.get_node_or_null("Canvas___FPSView/Speedometer") as Label
	var speedo_other := canvas_layer.get_node_or_null("Canvas___FPSView/Speedometer__1_") as Label
	if speedo != null:
		speedo.set_script(SpeedometerScript)
		speedo.set("text_target", speedo)
		speedo.set("other_text_target", speedo_other)


func _on_money_changed(new_money: float) -> void:
	if _money_text != null:
		_money_text.text = str(int(new_money))
