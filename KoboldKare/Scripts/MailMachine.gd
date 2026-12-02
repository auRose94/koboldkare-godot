extends Node3D
class_name MailMachine

@export var mail_sprite: Sprite2D
@export var stations: Array = []
@export var mail_animator: AnimationPlayer
@export var money_pile: PackedScene
@export var poof: Node
@export var sold_game_event: Node
@export var payout_location: Transform3D
@export var constructed: bool = true

var sell_source: AudioStreamPlayer
var read_only_stations: Array = []
var available_stations: Array = []
var wait: Tween = null
var total_worth: float = 0.0

func _is_initialized() -> bool:
	return true

func _ready() -> void:
	read_only_stations = stations.duplicate(true)

func local_use(kobold: Node) -> void:
	available_stations = []
	for station in stations:
		if station != null and station.has_method("is_usable"):
			available_stations.append(station)

func _on_mailbox_opened() -> void:
	pass

func can_use(kobold: Node) -> bool:
	return true

func use() -> void:
	pass

func is_all_stations_available() -> bool:
	return available_stations.is_empty()

func _on_swallowed(view_id: int) -> void:
	pass