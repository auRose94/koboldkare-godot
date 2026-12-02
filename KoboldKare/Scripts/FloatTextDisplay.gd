extends Label

# FloatTextDisplay - Godot 4 port of Unity's FloatTextDisplay
# Displays a money value with a smooth transition when it changes.
# Attach this script to a Label node. The parent hierarchy must contain a
# MoneyHolder node with a signal 'money_changed' and a method 'get_money()'.

@export var starting_text: String = ""

var _money_holder: Node
var _old_money: float = 0.0
var _tween: Tween

func _ready():
	# Find the MoneyHolder in the parent hierarchy
	var parent = get_parent()
	while parent != null:
		if parent.has_signal("money_changed"):
			_money_holder = parent
			break
		parent = parent.get_parent()
	
	if _money_holder == null:
		push_error("MoneyHolder not found in parent hierarchy")
		return
	
	# Connect to the money_changed signal
	_money_holder.money_changed.connect(_on_money_changed)
	
	# Set initial text
	_old_money = _money_holder.get_money()
	text = starting_text + str(round(_old_money))

func _on_money_changed(new_money: float):
	# Kill any existing tween to avoid overlap
	if _tween and _tween.is_valid():
		_tween.kill()
	
	# Create a new tween to animate the money value over 1 second
	_tween = create_tween()
	_tween.tween_method(_update_text, _old_money, new_money, 1.0)

func _update_text(value: float):
	_old_money = value
	text = starting_text + str(round(value))
