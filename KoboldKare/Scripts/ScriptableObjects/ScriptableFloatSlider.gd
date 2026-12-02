extends HSlider
## ScriptableFloatSlider - A slider that binds to a custom resource (ScriptableFloat).
## It syncs the slider value with the resource's value, min, and max.

@export var val: Resource

func _ready() -> void:
	if val != null:
		min_value = val.min
		max_value = val.max
		value = val.value
		# Listen for external changes to the resource
		val.changed.connect(_on_val_changed)
	# Listen for user changes to the slider
	value_changed.connect(_on_value_changed)

func _on_value_changed(new_value: float) -> void:
	if val != null:
		val.value = new_value

func _on_val_changed() -> void:
	if val != null:
		# Update slider when resource changes externally
		value = val.value