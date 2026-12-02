extends Node
class_name DragonMailHandler

# Singleton pattern replacement (assuming this is handled elsewhere or removed)

@export var view_main: Control

static var inst: DragonMailHandler = null
@export var send_donation_box: PackedScene
@export var receive_donation_box: PackedScene

func _ready() -> void:
	inst = self

func toggle() -> void:
	if view_main != null:
		view_main.visible = not view_main.visible
