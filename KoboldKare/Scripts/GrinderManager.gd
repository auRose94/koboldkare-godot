## Kobold Grinder Manager Class
# Note: Due to heavy reliance on Photon networking in the original Unity code,
# significant parts of this class dealing with remote procedure calls (RPC) and
# network state management have been removed or heavily modified for local Godot 4 usage.

class_name GrinderManager
extends Area3D

## Signal Emitting When Grinding Occurs
signal ground_grind(kobold: Kobold)

## Static listener list (C# `public static event GrindedObjectAction grindedObject;`)
static var _ground_grind_listeners: Array[Callable] = []

static func add_ground_grind_listener(action: Callable) -> void:
	if action not in _ground_grind_listeners:
		_ground_grind_listeners.append(action)

static func remove_ground_grind_listener(action: Callable) -> void:
	_ground_grind_listeners.erase(action)

@export var grind_sound: AudioStreamPlayer3D
@export var animator: AnimationPlayer
@export var deny: AudioStreamPlayer3D
@export var grinder_collider: Area3D
@export var station: Node

# Internal variables
var grinding: bool = false
var cached_grindings: Array[Area3D] = []


func _ready() -> void:
	area_entered.connect(_on_grinding_area_entered)


## Determines if the machine can be used by a Kobold character (k).
func is_usable(k: Kobold) -> bool:
	if k == null or grinding:
		return false
	return k.energy >= 1.0


## The primary function to use the grinder. This will initiate the process.
func activate() -> void:
	if grinding:
		return
	grinding = true
	_run_grinding()


## Simulates consuming energy while grinding and running the machine.
func _run_grinding() -> void:
	if grind_sound:
		grind_sound.play()
	if animator:
		animator.play("Cranking")

	await get_tree().create_timer(2.0).timeout

	grinding = false


## Called when an area enters the grinding collider.
func _on_grinding_area_entered(area: Node) -> void:
	if not grinding:
		return

	# Only grind kobolds, and only once per entered area.
	if area is Kobold and not area in cached_grindings:
		var kobold := area as Kobold
		cached_grindings.append(kobold)
		_grind_body(kobold)


func _grind_body(kobold: Kobold) -> void:
	ground_grind.emit(kobold)
	for cb in _ground_grind_listeners.duplicate():
		cb.call(kobold)
	if grind_sound and not grind_sound.playing:
		grind_sound.play()
	# The target character is ground up (replaces PhotonNetwork.Destroy).
	kobold.queue_free()
