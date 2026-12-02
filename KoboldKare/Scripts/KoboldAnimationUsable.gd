class_name KoboldAnimationUsable
extends Node3D

# Reference to the Kobold and CharacterControllerAnimator nodes
@export var self_kobold: Kobold
@export var animator: CharacterControllerAnimator

# Cache for kobolds involved in the animation
var kobold_cache: Array[Kobold] = []

# Group name for animation station sets
const ANIMATION_SET_GROUP = "AnimationSet"

func _ready():
	kobold_cache = []
	# If not exported, try to find them as children
	if not self_kobold:
		self_kobold = get_node_or_null("Kobold") as Kobold
	if not animator:
		animator = get_node_or_null("CharacterControllerAnimator") as CharacterControllerAnimator

func get_sprite(_k: Kobold) -> Texture2D:
	# Return the sprite associated with this usable
	return get_meta("sprite", null) as Texture2D

func can_use(k: Kobold) -> bool:
	if k.get_energy() == 0 or self_kobold.get_energy() == 0:
		return false
	kobold_cache.clear()
	kobold_cache.append(self_kobold)
	kobold_cache.append(k)
	if animator and animator.try_get_animation_station_set():
		var test_set = animator.get_animation_station_set()
		for station in test_set.get_animation_stations():
			if station.info.user != null and station.info.user != self_kobold and station.info.user != k and station.info.user.get_energy() > 0:
				kobold_cache.append(station.info.user)
	var target_set = get_animation_station_set(global_position, kobold_cache.size())
	return target_set != null

func local_use(k: Kobold) -> void:
	kobold_cache.clear()
	kobold_cache.append(self_kobold)
	kobold_cache.append(k)
	if animator and animator.try_get_animation_station_set():
		var test_set = animator.get_animation_station_set()
		for station in test_set.get_animation_stations():
			if station.info.user != null and station.info.user != self_kobold and station.info.user != k:
				kobold_cache.append(station.info.user)
	
	var target_set = get_animation_station_set(global_position, kobold_cache.size())
	if target_set != null:
		for i in range(kobold_cache.size()):
			# Directly call the begin animation method on each kobold
			kobold_cache[i].begin_animation(target_set, i)

func get_animation_station_set(position: Vector3, needed_slots: int) -> Node:
	# If already animating and enough slots, return current set
	if animator and animator.try_get_animation_station_set():
		var test_set = animator.get_animation_station_set()
		if test_set.get_animation_stations().size() >= needed_slots:
			return test_set
	
	# Find all nodes in the AnimationSet group
	var candidates = get_tree().get_nodes_in_group(ANIMATION_SET_GROUP)
	var best_set: Node = null
	var best_distance: float = INF
	for node in candidates:
		if node.has_method("get_animation_stations"):
			var stations = node.get_animation_stations()
			if stations.size() < needed_slots:
				continue
			var distance = position.distance_to(node.global_position)
			if distance < best_distance:
				best_set = node
				best_distance = distance
	return best_set
