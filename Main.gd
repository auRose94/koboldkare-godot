extends Node3D

const GameplayHUDScript := preload("res://KoboldKare/Scripts/GameplayHUD.gd")

@export var default_map: String = "MainMap"   # Kobold Farm - the base game map
@export var player_scene: PackedScene = preload("res://scenes/player.tscn")

var player: Node = null


func _ready() -> void:
	if MapLoader.instance != null:
		MapLoader.instance.map_completed.connect(_on_map_completed)
		var requested_map := _requested_map()
		if not requested_map.is_empty():
			MapLoader.instance.configure(self)
			MapLoader.instance.load_map(requested_map)
			return
	# Load MainMenu as the first scene
	var menu_scene = load("res://MainMenu.tscn")
	if menu_scene != null:
		var menu = menu_scene.instantiate()
		add_child(menu)
		print("KoboldKare Godot port: MainMenu loaded")
	else:
		push_error("Main: Failed to load MainMenu.tscn")


func _requested_map() -> String:
	var args := OS.get_cmdline_args()
	for i in range(args.size()):
		var arg: String = args[i]
		if arg == "--map" and i + 1 < args.size():
			return args[i + 1]
		if arg.begins_with("--map="):
			return arg.trim_prefix("--map=")
	return ""


func _requested_view() -> String:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--view="):
			return arg.trim_prefix("--view=")
	return "spawn"


func _on_map_completed(_map_name: String) -> void:
	call_deferred("_finish_map_loaded")


func _finish_map_loaded() -> void:
	GameManager.set_in_level(true)
	var map := get_node_or_null("Map")
	if map == null:
		return
	_disable_map_cameras(map)
	_spawn_player(MapLoader.instance.get_spawn_transform())
	# Unity shows the gameplay HUD (stars/money/speedometer/hints) in-level.
	if player != null:
		var hud := GameplayHUDScript.new()
		add_child(hud)
		hud.setup(player)


func _disable_map_cameras(map: Node) -> void:
	for node in map.find_children("*", "Camera3D", true, false):
		var camera := node as Camera3D
		if camera != null:
			camera.current = false


func _spawn_player(spawn: Transform3D) -> void:
	if player_scene == null:
		push_error("Main: player scene is not assigned")
		return
	player = player_scene.instantiate()
	if player == null:
		push_error("Main: failed to instantiate player scene")
		return
	player.name = "Player"
	add_child(player)
	# Root is the CharacterBody3D directly
	var body := player as CharacterBody3D
	if body == null:
		push_error("Main: player scene root is not CharacterBody3D")
		return
	body.global_transform = spawn
	# Camera policy: the player scene owns its view (first-person rig by
	# default, orbit on demand). The only exception is the map-audit parity
	# hack: an explicit --map + --view=farm/<other> pins the orbit camera to
	# the audited Unity framing for screenshot comparisons. A plain --map or
	# menu boot must NEVER touch the cameras.
	var camera := player.get_node_or_null("Camera") as Camera3D
	var view := _requested_view()
	if camera != null and not _requested_map().is_empty() and view != "spawn":
		camera.set_process(false)
		camera.top_level = true
		if view == "farm":
			camera.global_position = Vector3(-144.085, 30.356, -268.569)
			camera.look_at(Vector3(-170.0, 18.0, -300.0), Vector3.UP)
		else:
			camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(-175.060, 18.212, -315.601))
		camera.current = true
		var first_person := player.get_node_or_null("FirstPersonCamera") as Camera3D
		if first_person != null:
			first_person.current = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _find_floor(from: Vector3) -> Vector3:
	"""Find the nearest walkable floor to the spawn point.
	Map collision from exported glTF may not be directly below the Unity spawn
	point. Search all StaticBody3D nodes and place the player on the nearest one."""
	var map := get_node_or_null("Map")
	if map == null:
		return from + Vector3.UP * 2.0
	var bodies := map.find_children("*", "StaticBody3D", true, false)
	if bodies.is_empty():
		return from + Vector3.UP * 2.0
	var best_dist := INF
	var best_pos := from + Vector3.UP * 2.0
	for body in bodies:
		var pos: Vector3 = body.global_position
		var diff := pos - from
		var dist_sq := diff.length_squared()
		if dist_sq < best_dist:
			best_dist = dist_sq
			best_pos = pos
	return best_pos + Vector3.UP * 0.5
