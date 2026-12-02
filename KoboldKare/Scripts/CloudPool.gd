extends Node3D
class_name CloudPool

@export var cloud_scene: PackedScene
@export var pool_size: int = 10
@export var area_size: Vector3 = Vector3(10, 5, 10)
@export var area_center_offset: Vector3 = Vector3(0, 0, 0)

const DEFAULT_CLOUD_SCENE_PATH = "res://prefabs/CloudPrefab.tscn"

var cloud_bounds: AABB
var spawned_clouds: Array[Cloud] = []
var available_clouds: Array[Cloud] = []

func _ready():
	# Load default scene if not assigned
	if cloud_scene == null:
		cloud_scene = load(DEFAULT_CLOUD_SCENE_PATH)
	if not cloud_scene is PackedScene:
		push_error("CloudPool: Could not load cloud scene at " + DEFAULT_CLOUD_SCENE_PATH)
		return

	# Compute bounds
	var area_node := get_node_or_null("Area")
	var center: Vector3
	if area_node:
		center = area_node.global_position
	else:
		center = global_position
	center += area_center_offset
	center.y += area_size.y * 0.25
	cloud_bounds = AABB(center - area_size / 2, area_size)

	# Initialize pool
	for i in range(pool_size):
		var cloud = _create_cloud()
		if cloud:
			cloud.set_bounds(cloud_bounds)
			cloud.global_position = _random_position_in_bounds()
			spawned_clouds.append(cloud)
			available_clouds.append(cloud)

func _create_cloud() -> Cloud:
	if cloud_scene == null:
		return null
	var cloud = cloud_scene.instantiate()
	add_child(cloud)
	cloud.reset_trigger.connect(_on_cloud_reset)
	cloud.reset()
	cloud.visible = false
	return cloud

func _on_cloud_reset(cloud: Cloud):
	if not available_clouds.has(cloud):
		available_clouds.append(cloud)

func _random_position_in_bounds() -> Vector3:
	var x = randf_range(cloud_bounds.position.x, cloud_bounds.position.x + cloud_bounds.size.x)
	var y = randf_range(cloud_bounds.position.y, cloud_bounds.position.y + cloud_bounds.size.y)
	var z = randf_range(cloud_bounds.position.z, cloud_bounds.position.z + cloud_bounds.size.z)
	return Vector3(x, y, z)

func _exit_tree():
	for cloud in spawned_clouds:
		if cloud:
			cloud.queue_free()
