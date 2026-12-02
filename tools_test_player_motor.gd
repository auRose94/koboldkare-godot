extends Node
## Headless gate (scene form — physics frames): Quake/GoldSrc player motor.
##
## Contract (world = floor + 30° ramp + 0.45 m step box, player injected with
## synthetic input via read_input=false):
##   * ground run        -> reaches ~speed, no floor penetration, no bounce
##                          (y variance after settling below 2 cm)
##   * friction stop     -> releasing input stops the player (< 0.5 m/s)
##   * auto-hop          -> holding jump re-jumps on every landing
##   * bhop              -> hop frames preserve horizontal speed (no ground
##                          friction on the jump tick)
##   * air strafe        -> perpendicular air input GAINS horizontal speed
##   * step-up           -> walking into a 0.45 m box ends on top of it
##   * slope             -> walking up the 30° ramp ascends

const MotorScript := preload("res://KoboldKare/Scripts/KoboldCharacterController.gd")

var player: CharacterBody3D = null
var why: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_world()
	_run()


func _build_world() -> void:
	var floor_body := _box(Vector3(30, 1, 30), Vector3(0, -0.5, 0))
	floor_body.name = "Floor"
	# ramp: 30 degrees, LOW edge facing the player (+z side)
	var ramp := _box(Vector3(8, 0.5, 6), Vector3(0, 0.5, -8.5))
	ramp.rotation.x = deg_to_rad(30)
	ramp.name = "Ramp"
	# step box: 0.45 m tall, 1 m deep, 4 m wide at z = +4
	var step := _box(Vector3(4, 0.45, 1), Vector3(0, 0.225, 5))
	step.name = "StepBox"


func _box(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	add_child(body)
	return body


func _spawn_player(pos: Vector3) -> void:
	if player != null:
		player.queue_free()
	player = CharacterBody3D.new()
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.2
	collision.shape = capsule
	player.add_child(collision)
	player.set_script(MotorScript)
	player.read_input = false   # synthetic injection, not the Input singleton
	player.position = pos
	add_child(player)


func _frames(n: int, dir: Vector3 = Vector3.ZERO, jump: bool = false) -> void:
	for i in range(n):
		player.input_dir = dir
		player.input_jump = jump
		await get_tree().physics_frame


func _run() -> void:
	var floor_top := 0.0

	# --- 1. ground run: speed, no penetration, no bounce. (Lane at x=-10,
	# away from the ramp/step obstacles.)
	_spawn_player(Vector3(-10, 1.2, 0))
	await get_tree().physics_frame
	await _frames(90, Vector3(0, 0, -1))   # run forward 1.5 s
	var horiz := Vector2(player.velocity.x, player.velocity.z).length()
	if horiz < 6.5:
		why.append("ground run reached only %.2f m/s (expected ~8)" % horiz)
	var penetration := (player.position.y - 0.6) - floor_top
	if penetration < -0.05:
		why.append("player penetrated the floor by %.3f m" % -penetration)
	var samples: Array[float] = []
	for i in range(30):
		await get_tree().physics_frame
		samples.append(player.position.y)
	var bounce: float = samples.max() - samples.min()
	if bounce > 0.02:
		why.append("player bounces on the floor (y variance %.3f m over 30 frames)" % bounce)

	# --- 2. friction stop.
	await _frames(100)
	var stopped := Vector2(player.velocity.x, player.velocity.z).length()
	if stopped > 0.5:
		why.append("friction left %.2f m/s after 100 frames (expected near-stop)" % stopped)

	# --- 3+4. bhop: hold jump + forward; hop frames must preserve speed.
	_spawn_player(Vector3(0, 1.2, 0))
	await get_tree().physics_frame
	var hops := 0
	var was_air := false
	var max_speed := 0.0
	for i in range(180):
		player.input_dir = Vector3(0, 0, -1)
		player.input_jump = true
		await get_tree().physics_frame
		var h := Vector2(player.velocity.x, player.velocity.z).length()
		max_speed = maxf(max_speed, h)
		var airborne := not player.is_on_floor()
		if was_air and not airborne:
			hops += 1
		was_air = airborne
	if hops < 2:
		why.append("holding jump produced only %d landings (auto-hop broken)" % hops)
	if max_speed < 4.0:
		why.append("bhop lost too much speed (max %.2f m/s over 3 s of hopping)" % max_speed)

	# --- 5. air strafe gain: jump straight, then strafe mid-air.
	_spawn_player(Vector3(0, 1.2, 0))
	await get_tree().physics_frame
	await _frames(20, Vector3(0, 0, -1))          # build ground speed
	var takeoff := Vector2(player.velocity.x, player.velocity.z).length()
	player.input_jump = true                        # jump
	await get_tree().physics_frame
	await _frames(30, Vector3(-1, 0, 0))            # strafe sideways mid-air
	var landing_speed := Vector2(player.velocity.x, player.velocity.z).length()
	if landing_speed <= takeoff:
		why.append("air strafe gained no speed (takeoff %.2f -> landing %.2f)" % [takeoff, landing_speed])

	# --- 6. step-up: walk into the 0.45 m box; PASS the moment the player is
	# standing on top (it crosses the 1 m box quickly).
	_spawn_player(Vector3(0, 1.2, 3.2))
	await get_tree().physics_frame
	var on_top := false
	for i in range(90):
		player.input_dir = Vector3(0, 0, 1)
		await get_tree().physics_frame
		if player.position.y >= 1.0:
			on_top = true
			break
	if not on_top:
		why.append("step-up failed: never reached the box top (y=%.2f at z=%.2f)" % [player.position.y, player.position.z])

	# --- 7. slope: walk up the 30° ramp; assert the ASCENT (stop mid-ramp).
	_spawn_player(Vector3(0, 1.2, -4.6))
	await get_tree().physics_frame
	await _frames(20)
	var y_start := player.position.y
	var y_max := y_start
	for i in range(90):
		player.input_dir = Vector3(0, 0, -1)
		await get_tree().physics_frame
		y_max = maxf(y_max, player.position.y)
	if y_max < y_start + 1.0:
		why.append("slope walk failed: climbed only %.2f m on the 30° ramp" % (y_max - y_start))

	# --- 8. input-map wiring: Rose's named actions drive a read_input=true
	# player through the real Input singleton.
	for action in ["Move Forward", "Move Left", "Move Right", "Move Backward", "Jump", "Walk", "Crouch Down", "Crouch Up", "First Person", "Third Person", "Change Camera"]:
		if not InputMap.has_action(action):
			why.append("input action missing from the project map: " + action)
	var input_player: CharacterBody3D = null
	if why.is_empty():
		_spawn_player(Vector3(-10, 1.2, 4))
		input_player = player
		input_player.read_input = true
		await get_tree().physics_frame
		Input.action_press("Move Forward")
		var moved := false
		for i in range(60):
			Input.action_press("Move Forward")
			await get_tree().physics_frame
			if player.velocity.z < -1.0:
				moved = true
				break
		if not moved:
			why.append("input map 'Move Forward' did not drive the controller")
		else:
			Input.action_press("Jump")
			var left_ground := false
			for i in range(30):
				Input.action_press("Move Forward")
				Input.action_press("Jump")
				await get_tree().physics_frame
				if not player.is_on_floor():
					left_ground = true
					break
			if not left_ground:
				why.append("input map 'Jump' did not lift the player")
		Input.action_release("Move Forward")
		Input.action_release("Jump")

	if why.is_empty():
		print("MOTOR GATE PASS: run/friction/auto-hop/bhop/air-strafe/step-up/slope")
		get_tree().quit(0)
	else:
		for w in why:
			print("  MOTOR FAIL: ", w)
		get_tree().quit(1)
