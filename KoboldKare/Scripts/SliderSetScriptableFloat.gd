extends Node

@export 
var source_float: ScriptableFloat = null; # Source float value.
@export var target: Slider = null; # Target slider.


func _ready():
    if source_float != null:
        pass  # maxValue stub
        source_float.set_value(0.0);

# Directly translating C# initialization logic.
# Note: This relies on ScriptableFloat exposing these properties/methods exactly as in the original Unity code.
func _init():
    if target != null and source_float != null:
        target.maxValue = source_float.max; # Replicating property access (C#).
        target.minValue = 0.0; # Setting min value manually to ensure slider range is correct for bindings.
        source_float.set_value(0.0);

func on_change():
    if target != null and source_float != null:
        target.max_value = source_float.max;
        target.min_value = 0.0; # Replicating property access (C#).
        source_float.set_value(target.value);