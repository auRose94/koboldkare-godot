extends Node3D

@export var text: Label3D

var next_update: int = 64
var frame_count: int = 0
const FADE_DISTANCE: float = 5.0

func _ready():
	# Initialize if needed
	pass

func _process(delta):
	frame_count += 1
	if frame_count >= next_update:
		frame_count = 0
		_update_float()

func _update_float():
	var camera = get_viewport().get_camera_3d()
	if camera == null:
		return
	var target_pos = camera.global_position
	var distance = global_position.distance_to(target_pos)
	look_at(target_pos, Vector3.UP)
	if text:
		text.modulate.a = clampf(FADE_DISTANCE - distance, 0.0, 1.0)
	next_update = 1 if distance < FADE_DISTANCE + 1.0 else 64

func set_bounds(center: Vector3, size: Vector3):
	position = center
	scale = Vector3.ONE * size.length()

func set_text(new_text: String):
	if text:
		text.text = new_text
