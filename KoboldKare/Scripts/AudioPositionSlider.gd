extends Node3D
## AudioPositionSlider - Moves this node to the nearest point on a polyline defined by a list of points.
## Originally a Unity script, ported to Godot 4.

@export var points: Array[Node3D] = []  # List of points to form the polyline

var _listener: Node3D = null  # The audio listener (or fallback to camera)
var _nearest_point: Vector3 = Vector3.ZERO

func _ready() -> void:
	# Attempt to find an AudioListener3D node in the scene
	for node in get_tree().get_nodes_in_group("listener"):
		if node is AudioListener3D:
			_listener = node
			break
	# If none found, fallback to the current camera (if any)
	if _listener == null:
		var viewport := get_viewport()
		if viewport.get_camera_3d():
			_listener = viewport.get_camera_3d()


func _process(delta: float) -> void:
	if points.size() < 2 or _listener == null:
		return

	var listener_pos: Vector3 = _listener.global_position
	var min_dist := INF
	var last_point: Node3D = points[0]
	_nearest_point = last_point.global_position

	for i in range(1, points.size()):
		var current_point: Node3D = points[i]
		var segment_start: Vector3 = last_point.global_position
		var segment_end: Vector3 = current_point.global_position

		# Compute the projection of the listener onto the segment
		var segment_dir: Vector3 = segment_end - segment_start
		var segment_length_sq: float = segment_dir.length_squared()
		if segment_length_sq < 0.0001:
			# Degenerate segment, use start point
			var candidate: Vector3 = segment_start
			var dist: float = listener_pos.distance_to(candidate)
			if dist < min_dist:
				min_dist = dist
				_nearest_point = candidate
		else:
			var t: float = (listener_pos - segment_start).dot(segment_dir) / segment_length_sq
			t = clampf(t, 0.0, 1.0)
			var candidate: Vector3 = segment_start.lerp(segment_end, t)
			var dist: float = listener_pos.distance_to(candidate)
			if dist < min_dist:
				min_dist = dist
				_nearest_point = candidate

		last_point = current_point

	# Smoothly move towards the nearest point
	global_position = global_position.lerp(_nearest_point, delta * 8.0)

func _draw() -> void:
	# Debug drawing: lines between points and a small cube at the current position
	if points.size() < 2:
		return

	# Draw polyline
	var last_point: Node3D = points[0]
	for i in range(1, points.size()):
		var current_point: Node3D = points[i]

		last_point = current_point

	# Draw a small cube at the object's position
