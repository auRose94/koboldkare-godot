class_name UIInputPassthrough
## Makes exported UI canvases pass mouse events through to the world.
##
## Godot Controls default to mouse_filter = STOP, and the exporter bakes every
## uGUI panel full-rect with that default — so menu roots, HUD wrappers and map
## UI canvases act as invisible walls that consume mouse motion before it ever
## reaches the camera (no mouse-look) and clicks before they reach buttons
## under overlay panels. Unity's model is the opposite: Graphics only block
## when their raycastTarget is explicitly set, which the current export does
## not carry (the exporter should emit mouse_filter from m_RaycastTarget in a
## future round — see HANDOFF_UI_PORT.md).
##
## The sweep keeps genuine interactives clickable (buttons, scroll containers,
## sliders, text fields) and skips subtrees where blocking is intentional:
## call sites choose which roots to sweep (e.g. NOT the 18Check gate overlay,
## whose backdrop must block the menu behind it).

const INTERACTIVE_TYPES: Array[String] = [
	"Button", "ScrollContainer", "ScrollBar", "Slider", "LineEdit",
	"TextEdit", "CheckBox", "CheckButton", "OptionButton", "SpinBox",
]


static func sweep(root: Node, skip: Array[Node] = []) -> void:
	if root == null:
		return
	var stack: Array[Node] = [root]
	var skip_set := {}
	for s in skip:
		if s != null:
			skip_set[s] = true
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if skip_set.has(node):
			continue
		for child in node.get_children():
			stack.append(child)
		if node is Control:
			var control := node as Control
			if _is_interactive(control):
				continue
			if control.mouse_filter == Control.MOUSE_FILTER_STOP:
				control.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Type checks are by class so hand-tuned replacements (native sliders,
## checkboxes, scroll containers — see ui/HAND_TUNED.md) stay interactive.
static func _is_interactive(control: Control) -> bool:
	for type in INTERACTIVE_TYPES:
		if control.is_class(type):
			return true
	return false
