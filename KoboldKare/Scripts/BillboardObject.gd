extends Node3D
# BillboardObject - makes this node face the camera, updating less frequently when far away.

const FADE_DISTANCE: float = 10.0
const FAR_UPDATE_INTERVAL: int = 64
const NEAR_UPDATE_INTERVAL: int = 1

var _frame_counter: int = 0
var _next_update: int = 0

func _ready() -> void:
	# Initialize update interval
	_next_update = NEAR_UPDATE_INTERVAL

func _process(_delta: float) -> void:
	# Skip if not inside the scene tree
	if not is_inside_tree():
		return

	_frame_counter += 1
	if _frame_counter < _next_update:
		return
	_frame_counter = 0

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_next_update = FAR_UPDATE_INTERVAL
		return

	var distance := global_position.distance_to(cam.global_position)
	# Face the camera (the -Z axis points towards the camera)
	look_at(cam.global_position, Vector3.UP)

	# Adjust update frequency based on distance
	_next_update = NEAR_UPDATE_INTERVAL if distance < FADE_DISTANCE + 1.0 else FAR_UPDATE_INTERVAL