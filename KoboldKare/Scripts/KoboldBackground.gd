extends Control

@export var kobold: TextureRect
@export var trees: TextureRect
@export var mountain: TextureRect

func _process(delta: float) -> void:
	if not kobold or not trees or not mountain:
		return
	
	# Scale kobold with sine wave
	var time = Time.get_ticks_msec() / 1000.0
	var scale_y = 1.0 + sin(time * 2.2) * 0.03
	kobold.scale = Vector2(1.0, scale_y)
	
	# Mouse position relative to screen center
	var viewport_size = get_viewport().get_visible_rect().size
	var mouse_pos = get_viewport().get_mouse_position()
	var offset = mouse_pos - viewport_size * 0.5
	
	# Normalized distance (0 to 1) based on offset magnitude
	var distance01 = clamp(offset.length() / (viewport_size.length() * 0.5), 0.0, 1.0)
	
	# Apply quadratic ease-out
	var ease = 1.0 - (1.0 - distance01) * (1.0 - distance01)
	
	# Move layers with different parallax factors
	kobold.position = -offset * (ease * 0.1)
	trees.position = -offset * (ease * 0.05)
	mountain.position = -offset * (ease * 0.025)
