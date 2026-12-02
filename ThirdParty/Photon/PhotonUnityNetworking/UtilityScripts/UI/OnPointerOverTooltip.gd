extends Area3D
class_name OnPointerOverTooltip

## Static reference to the currently focused tooltip object (if any).
static var current_focus: Node = null

func _ready() -> void:
	# Enable mouse picking for this area.
	input_ray_pickable = true
	# Connect mouse enter/exit signals.
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _on_mouse_entered() -> void:
	current_focus = self

func _on_mouse_exited() -> void:
	if current_focus == self:
		current_focus = null

func _exit_tree() -> void:
	# If this object is destroyed while focused, clear the reference.
	if current_focus == self:
		current_focus = null