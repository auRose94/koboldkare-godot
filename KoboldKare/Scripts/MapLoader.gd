extends Node

## Persistent scene loader for built-in and dumped workshop maps.
## Unity keeps map keys, scene names, and display titles separate; preserve that
## distinction here so loading does not depend on a filename coincidence.

signal map_start_load(map_name: String)
signal map_load_progress(map_name: String, progress: float)
signal map_completed(map_name: String)
signal map_failed(map_name: String, reason: String)

static var instance: MapLoader = null

const MAP_SCENES := {
	"AC": {"path": "res://scenes/AC.tscn", "title": "AC"},
	"banditcommd": {"path": "res://scenes/banditcommd.tscn", "title": "H.C.C"},
	"CavernousCove_Scene": {"path": "res://scenes/CavernousCove_Scene.tscn", "title": "Cavernous Cove"},
	"7a599a28c789c434cb22c959b9b2ea2d": {"path": "res://scenes/mods/kk_construct.tscn", "title": "kk_construct"},
	"6eeb38cfc5e351446b4d270f48965753": {"path": "res://mods/2964696240/resources/scenes/1koboldisland1_v2.tscn", "title": "Kobold Island V2"},
	"KoboldTrain": {"path": "res://scenes/KoboldTrain.tscn", "title": "Kobold Express"},
	"bb6a1d198961d094d844b59a6684afa6": {"path": "res://scenes/mods/A_large_Forest.tscn", "title": "A large Forest"},
	"MainMap": {"path": "res://resources/scenes/mainmap.tscn", "title": "Kobold Farm"},
	"MainMapLegacy": {"path": "res://scenes/mods/MainMap_mod.tscn", "title": "MainMap (Old map)"},
	"MainMapRestored": {"path": "res://scenes/mods/Kobold_Farm.tscn", "title": "MainMap (Restored unused content)"},
	"MainMapPlusPlus": {"path": "res://scenes/mods/MainMap_pp.tscn", "title": "MainMap++ (Day Cycle)"},
	"MainMapPlusPlusNight": {"path": "res://scenes/mods/MainMap_pp_Night.tscn", "title": "MainMap++ (Only Night)"},
	"ndscene": {"path": "res://scenes/ndscene.tscn", "title": "Neon Lovers"},
	"0c6ffbedbe30e144581cd7e089bce088": {"path": "res://scenes/mods/Kobold_Farm.tscn", "title": "MainMap (Restored unused content)"},
	"5b5329e350db6804590f235e4797df03": {"path": "res://scenes/mods/Novalis_mod.tscn", "title": "Novalis"},
	"Overpass69": {"path": "res://scenes/Overpass69.tscn", "title": "Overpass 69"},
	"SP": {"path": "res://scenes/SP.tscn", "title": "Steam Peak"},
	"stationxe": {"path": "res://scenes/stationxe.tscn", "title": "Station-XE"}
}

const MAP_ALIASES := {
	"construct": "7a599a28c789c434cb22c959b9b2ea2d",
	"kk_construct": "7a599a28c789c434cb22c959b9b2ea2d",
	"kobold_island_v5": "6eeb38cfc5e351446b4d270f48965753",
	"Kobold Island V2": "6eeb38cfc5e351446b4d270f48965753",
	"LargeForestLatest": "bb6a1d198961d094d844b59a6684afa6",
	"A large Forest": "bb6a1d198961d094d844b59a6684afa6",
	"6e526b4b02d74304da54674720eaf458": "MainMapLegacy",
	"bff939abe1a35584fa262e36e2d24201": "MainMapPlusPlus",
	"f816649a54b5dfd4ea064395cecf5a8b": "MainMapPlusPlusNight",
	"MainMap (Kobold Farm)": "MainMap",
	"MainMap (Old map)": "MainMapLegacy",
	"MainMap (Restored unused content)": "MainMapRestored",
	"MainMap++ (Day Cycle)": "MainMapPlusPlus",
	"MainMap++ (Only Night)": "MainMapPlusPlusNight",
	"NewMap": "0c6ffbedbe30e144581cd7e089bce088",
	"Restored unused content": "0c6ffbedbe30e144581cd7e089bce088",
	"Kobold Farm": "MainMap",
	"MainMap__": "MainMapPlusPlus",
	"MainMap++": "MainMapPlusPlus",
	"MainMap__night2": "MainMapPlusPlusNight",
	"MainMap++ Night": "MainMapPlusPlusNight",
	"Novalis": "5b5329e350db6804590f235e4797df03",
	"AlpineAche Hub": "AC",
	"H.C.C": "banditcommd",
	"Cavernous Cove": "CavernousCove_Scene",
	"Kobold Express": "KoboldTrain",
	"Neon Lovers": "ndscene",
	"Overpass 69": "Overpass69",
	"Steam Peak": "SP",
	"Station-XE": "stationxe"
}

var host: Node = null
var current_map: Node = null
var current_map_key: String = ""
var current_scene_path: String = ""
var last_error: String = ""
var _loading: bool = false


func _ready() -> void:
	if instance != null and instance != self:
		queue_free()
		return
	instance = self


func configure(p_host: Node) -> void:
	host = p_host


func _canonical_key(map_name: String) -> String:
	var requested := map_name.strip_edges()
	if MAP_SCENES.has(requested):
		return requested
	if MAP_ALIASES.has(requested):
		return MAP_ALIASES[requested]
	var lower := requested.to_lower()
	for key in MAP_SCENES.keys():
		if str(key).to_lower() == lower:
			return str(key)
	for alias in MAP_ALIASES.keys():
		if str(alias).to_lower() == lower:
			return str(MAP_ALIASES[alias])
	return requested


func resolve_map_path(map_name: String) -> String:
	var requested := map_name.strip_edges()
	if requested.begins_with("res://") and ResourceLoader.exists(requested):
		return requested
	var key := _canonical_key(requested)
	var record: Dictionary = MAP_SCENES.get(key, {})
	var path := str(record.get("path", ""))
	return path if not path.is_empty() and ResourceLoader.exists(path) else ""


func map_title(map_name: String) -> String:
	var key := _canonical_key(map_name)
	var record: Dictionary = MAP_SCENES.get(key, {})
	return str(record.get("title", map_name))


func available_maps() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in MAP_SCENES.keys():
		var record: Dictionary = MAP_SCENES[key].duplicate()
		record["key"] = key
		record["available"] = ResourceLoader.exists(str(record.get("path", "")))
		result.append(record)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("title", "")) < str(b.get("title", "")))
	return result


func load_map(map_name: String, parent: Node = null) -> Node:
	if _loading:
		push_warning("MapLoader: ignoring map request while another map is loading")
		return current_map
	var key := _canonical_key(map_name)
	var path := resolve_map_path(map_name)
	map_start_load.emit(map_name)
	_loading = true
	last_error = ""
	if path.is_empty():
		return _fail_load(map_name, "No scene is registered for this map key")
	var packed := load(path) as PackedScene
	if packed == null:
		return _fail_load(map_name, "Could not load " + path)
	var target := parent if parent != null else host
	if target == null:
		target = get_tree().current_scene
	if target == null:
		return _fail_load(map_name, "No scene host is available")
	if current_map != null and is_instance_valid(current_map):
		current_map.free()
	var next_map := packed.instantiate()
	if next_map == null:
		return _fail_load(map_name, "Could not instantiate " + path)
	_strip_dumped_player(next_map)
	next_map.name = "Map"
	target.add_child(next_map)
	_build_collision(next_map, _canonical_key(map_name))
	# Map-borne UI canvases must not wall the mouse off from the world.
	UIInputPassthrough.sweep(next_map)
	current_map = next_map
	current_map_key = _canonical_key(map_name)
	current_scene_path = path
	_loading = false
	map_completed.emit(map_name)
	return current_map


## Threaded map load: keeps the main thread responsive (big exported maps
## block the blocking load() for tens of seconds), uses Godot's sub-thread
## resource loading, and reports progress 0..1 via map_load_progress for a
## loading bar. Same contract as load_map but awaited; existing
## map_completed / map_failed signals fire as before.
func load_map_async(map_name: String, parent: Node = null) -> Node:
	if _loading:
		push_warning("MapLoader: ignoring map request while another map is loading")
		return current_map
	var path := resolve_map_path(map_name)
	map_start_load.emit(map_name)
	_loading = true
	last_error = ""
	if path.is_empty():
		return _fail_load(map_name, "No scene is registered for this map key")
	var err := ResourceLoader.load_threaded_request(path, "PackedScene", true)
	if err != OK:
		return _fail_load(map_name, "Could not start threaded load of " + path)
	var progress: Array = []
	while true:
		var status := ResourceLoader.load_threaded_get_status(path, progress)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var value: float = progress[0] if progress.size() > 0 else 0.0
			map_load_progress.emit(map_name, clampf(value, 0.0, 1.0))
			await get_tree().process_frame
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			map_load_progress.emit(map_name, 1.0)
			break
		else:
			return _fail_load(map_name, "Threaded load failed (%d) for %s" % [status, path])
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	if packed == null:
		return _fail_load(map_name, "Could not load " + path)
	var target := parent if parent != null else host
	if target == null:
		target = get_tree().current_scene
	if target == null:
		return _fail_load(map_name, "No scene host is available")
	if current_map != null and is_instance_valid(current_map):
		current_map.free()
	var next_map := packed.instantiate()
	if next_map == null:
		return _fail_load(map_name, "Could not instantiate " + path)
	_strip_dumped_player(next_map)
	next_map.name = "Map"
	target.add_child(next_map)
	_build_collision(next_map, _canonical_key(map_name))
	# Map-borne UI canvases must not wall the mouse off from the world.
	UIInputPassthrough.sweep(next_map)
	current_map = next_map
	current_map_key = _canonical_key(map_name)
	current_scene_path = path
	_loading = false
	map_completed.emit(map_name)
	return current_map


## Name-keyed geometry classification (the export does not carry Unity's
## MeshCollider/MeshRenderer/trigger component state, but KK's naming is
## consistent):
##   * *Zone* / *Volume* / *Safety* — trigger volumes: hidden, no collision
##     (the SafeZone box was trapping the player inside its sealed trimesh).
##   * *Collision* / *Collider* — physics-only meshes: hidden, trimesh built.
##   * *Door* (not Cabinet/Jamb/Lights/Location) — grabbable physics props:
##     RigidBody3D + GrabbableProp so the Grabber can pick them up.
##   * everything else — rendered + trimesh collision as before.
const ZONE_KEYWORDS: Array[String] = ["zone", "volume", "safezone", "safety", "trigger"]
const FOLIAGE_KEYWORDS: Array[String] = ["foliage", "grassblade"]
const COLLIDER_KEYWORDS: Array[String] = ["collision", "collider"]
const DOOR_KEYWORDS: Array[String] = ["door"]
const DOOR_EXCLUDE_KEYWORDS: Array[String] = ["cabinet", "jamb", "lights", "location", "frame", "window"]

const GrabbablePropScript := preload("res://KoboldKare/Scripts/GrabbableProp.gd")

var doors_converted := 0


func _build_collision(map_root: Node, map_key: String = "") -> void:
	current_map_key = map_key
	var built := 0
	var hidden := 0
	var stack: Array[Node] = [map_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh == null:
				continue
			if mesh_instance.get_node_or_null("Collision") != null:
				continue
			var kind := _classify(mesh_instance)
			match kind:
				"zone":
					mesh_instance.visible = false
					hidden += 1
				"foliage":
					hidden += 1   # rendered, but counted as non-solid
				"collider":
					mesh_instance.visible = false
					_add_trimesh(mesh_instance)
					built += 1
				"door", "rock":
					_convert_to_grabbable_prop(mesh_instance)
					built += 1
				_:
					_add_trimesh(mesh_instance)
					built += 1
	print("MapLoader: %d colliders, %d door props, %d trigger/zone meshes hidden" % [built, doors_converted, hidden])
	_ensure_environment(map_root)
	_attach_star_door_labels(map_root)


## Gray-sky fix: the scene export carries no WorldEnvironment/sun. If the map
## has neither, add a procedural-sky environment + a sun light, and load the
## exported per-map interior lights (resources/lights/<key>.tscn) when present.
func _ensure_environment(map_root: Node) -> void:
	if map_root.find_children("*", "WorldEnvironment", true, false).is_empty():
		var sky := Sky.new()
		sky.sky_material = ProceduralSkyMaterial.new()
		var environment := Environment.new()
		environment.background_mode = Environment.BG_SKY
		environment.sky = sky
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		environment.ambient_light_energy = 1.0
		var world_environment := WorldEnvironment.new()
		world_environment.name = "FallbackEnvironment"
		world_environment.environment = environment
		map_root.add_child(world_environment)
		var sun := DirectionalLight3D.new()
		sun.name = "FallbackSun"
		sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
		sun.light_energy = 1.2
		sun.shadow_enabled = true
		map_root.add_child(sun)
	var lights_path := "res://resources/lights/%s.tscn" % current_map_key
	if ResourceLoader.exists(lights_path):
		var lights: PackedScene = load(lights_path)
		if lights != null:
			var lights_instance: Node = lights.instantiate()
			lights_instance.name = "MapLights"
			map_root.add_child(lights_instance)
			print("MapLoader: loaded interior lights " + lights_path)


## StarDoors float a star-requirement label in front of them (Unity: TMP text
## on the door). The requirement value comes from the exported field dump.
func _attach_star_door_labels(map_root: Node) -> void:
	var doors := 0
	var stack: Array[Node] = [map_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		var unity_class: Variant = node.get("unity_class")
		if node is Node3D and unity_class != null and String(unity_class) == "StarDoor":
			var requirement := 1
			var fields: Variant = node.get("fields")
			if fields is Dictionary and (fields as Dictionary).has("starRequirement"):
				var value: Variant = (fields as Dictionary)["starRequirement"]
				if value is Dictionary:
					value = (value as Dictionary).get("value", 1.0)
				requirement = int(value)
			var label := Label3D.new()
			label.name = "StarRequirementLabel"
			label.text = "%d star%s" % [requirement, "" if requirement == 1 else "s"]
			label.font_size = 96
			label.pixel_size = 0.005
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.modulate = Color(1.0, 0.85, 0.3)
			label.position = Vector3(0.0, 1.2, 0.0)
			node.add_child(label)
			doors += 1
	if doors > 0:
		print("MapLoader: labeled %d StarDoor(s)" % doors)


func _classify(mesh_instance: MeshInstance3D) -> String:
	var lowered := String(mesh_instance.name).to_lower()
	var parent := mesh_instance.get_parent()
	if parent != null:
		lowered += " " + String(parent.name).to_lower()
	for keyword in ZONE_KEYWORDS:
		if lowered.contains(keyword):
			return "zone"
	# Foliage (grass blades, 169 instances on MainMap) renders but never
	# collides - walking into blade trimeshes felt like walls.
	for keyword in FOLIAGE_KEYWORDS:
		if lowered.contains(keyword):
			return "foliage"
	for keyword in DOOR_EXCLUDE_KEYWORDS:
		if lowered.contains(keyword):
			break
	var path := String(mesh_instance.get_path()).to_lower()
	if path.contains("soiltile") and lowered.contains("rock"):
		return "rock"   # farm-plot boulders: grab-and-throw to clear the plot
	for keyword in DOOR_KEYWORDS:
		if lowered.contains(keyword):
			return "door"
	for keyword in COLLIDER_KEYWORDS:
		if lowered.contains(keyword):
			return "collider"
	return "mesh"


func _add_trimesh(mesh_instance: MeshInstance3D) -> void:
	var shape := mesh_instance.mesh.create_trimesh_shape()
	if shape == null:
		return
	var body := StaticBody3D.new()
	body.name = "Collision"
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	mesh_instance.add_child(body)


## Doors (and plot rocks) become grabbable RigidBody props: the mesh
## reparents under a fresh RigidBody3D (world transform preserved) with CONVEX
## collision and a GrabbableProp marker the Grabber can find. The body spawns
## FROZEN - it holds perfectly still until grabbed, then wakes into a
## throwable physics prop (the hinge experiment was unstable in live maps and
## is retired; doors open by dragging the grabbed door aside).
func _convert_to_grabbable_prop(mesh_instance: MeshInstance3D) -> void:
	var world_transform := mesh_instance.global_transform
	var body := RigidBody3D.new()
	body.name = mesh_instance.name + "Prop"
	body.collision_layer = 1
	var previous_parent := mesh_instance.get_parent()
	previous_parent.remove_child(mesh_instance)
	body.add_child(mesh_instance)
	mesh_instance.transform = Transform3D.IDENTITY
	var collider := CollisionShape3D.new()
	# CONVEX, not trimesh: Godot never resolves concave-vs-concave pairs, so a
	# trimesh rigidbody falls straight through the trimesh floor.
	collider.shape = mesh_instance.mesh.create_convex_shape()
	body.add_child(collider)
	body.freeze = true   # frozen until grabbed: holds perfectly, grab wakes it
	var grabbable := Node3D.new()
	grabbable.name = "Grabbable"
	grabbable.set_script(GrabbablePropScript)
	body.add_child(grabbable)
	var parent_transform := previous_parent as Node3D
	if parent_transform != null:
		parent_transform.add_child(body)
		body.global_transform = world_transform
	else:
		mesh_instance.get_tree().current_scene.add_child(body)
	doors_converted += 1


func _fail_load(map_name: String, reason: String) -> Node:
	last_error = reason
	_loading = false
	map_failed.emit(map_name, reason)
	push_error("MapLoader: " + reason + " (requested " + map_name + ")")
	return null


func _strip_dumped_player(scene_root: Node) -> void:
	for child in scene_root.get_children():
		if child.name.begins_with("AlbinoDaddyclaw"):
			child.free()


func get_spawn_transform() -> Transform3D:
	if current_map == null or not is_instance_valid(current_map):
		return Transform3D(Basis.IDENTITY, Vector3(0, 2, 0))
	var spawn := current_map.find_child("PlayerSpawn", true, false) as Node3D
	if spawn == null:
		spawn = current_map.find_child("spawn", true, false) as Node3D
	if spawn != null:
		return spawn.global_transform
	return Transform3D(Basis.IDENTITY, Vector3(0, 2, 0))
