extends Area3D
class_name MoneyPile

@export var displays: Array[Node3D]
@export var use_sprite: Texture2D

var _worth: float = 0.0

func _ready() -> void:
	_update_displays()

func _set_worth(value: float) -> void:
	_worth = value
	_update_displays()

func _update_displays() -> void:
	if displays.is_empty():
		return
	var target_index: int = int(log(_worth) / log(5.0))
	target_index = clampi(target_index, 0, displays.size() - 1)
	for i in range(displays.size()):
		displays[i].visible = (i == target_index)

func use(kobold: Node) -> void:
	var money_holder = kobold.get_node_or_null("MoneyHolder")
	if money_holder:
		money_holder.add_money(_worth)
	queue_free()

func save() -> Dictionary:
	return {"worth": _worth}

func load(data: Dictionary) -> void:
	if data.has("worth"):
		_set_worth(data["worth"])
