extends Node3D
class_name RenderSettingsInterface

@export var ambient_intensity: float = 0.5
@export var target_value: float = 0.5
@export var current_value: float = 0.5
@export var global_setting: Callable = Callable()

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func apply_settings() -> void:
	pass