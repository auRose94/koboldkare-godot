extends Node3D
class_name WeatherManager
## WeatherManager — ported from C# WeatherManager.cs
## Rain amount (0-1), fog transitions, midnight random rain, dust/rain VFX and audio.
## Unity coroutines become Godot await loops; RenderSettings fog becomes the
## scene's WorldEnvironment (see FogDayAdjuster for the same pattern).

@export var rain_amount: float = 0.0
@export var fog_range_when_raining: float = 100.0
@export var fog_color_when_raining: Color = Color.GRAY
@export var skybox_material: Material
@export var dust: GPUParticles3D
@export var rain: GPUParticles3D
@export var rain_backup: GPUParticles3D
@export var rain_sounds: AudioStreamPlayer3D
@export var thunder_sounds: AudioStreamPlayer3D
@export var midnight_event: GameEventGeneric
@export var splash_material: Material

var orig_fog_range: float = 0.0
var orig_fog_color: Color = Color.GRAY
var cached_camera: Camera3D = null
var rain_contents: ReagentContents = null
var is_raining: bool = false

var _environment: Environment = null
var _rain_running: bool = false
var _stopping: bool = false


func _ready() -> void:
	# C# Awake: capture original fog settings and listen for midnight.
	_environment = _find_environment()
	if _environment:
		orig_fog_range = _environment.fog_density
		orig_fog_color = _environment.fog_light_color
	if midnight_event:
		midnight_event.event_triggered.connect(_on_midnight)
	rain_contents = ReagentContents.new()
	if rain_sounds:
		rain_sounds.playing = false
	if thunder_sounds:
		thunder_sounds.playing = false


func _exit_tree() -> void:
	# C# OnDestroy
	if skybox_material:
		_set_skybox_param("_CloudDensityOffset", -0.3)
		_set_skybox_param("_Brightness", 0.5)
	if midnight_event and midnight_event.event_triggered.is_connected(_on_midnight):
		midnight_event.event_triggered.disconnect(_on_midnight)
	_rain_running = false
	_stopping = false


func _process(delta: float) -> void:
	# C# Update
	if dust:
		dust.visible = not is_zero_approx(rain_amount)
	if skybox_material:
		_set_skybox_param("_CloudDensityOffset", lerpf(-0.75, 0.1, rain_amount))
		_set_skybox_param("_Brightness", lerpf(0.5, 0.25, rain_amount))
	# C# LateUpdate: keep the weather VFX above the camera.
	var cam := _get_camera()
	if cam:
		global_position = cam.global_position + Vector3.UP * 10.0


func _on_midnight(_data = null) -> void:
	stop_rain()
	randomly_rain(0.15)


# C# Rain() coroutine: ramp to full rain, then every 100s fill raincatchers + thunder.
func _rain_routine() -> void:
	_rain_running = true
	is_raining = true
	if rain_sounds:
		rain_sounds.playing = true
	if thunder_sounds:
		thunder_sounds.playing = true
	while _rain_running and rain_amount < 1.0:
		var delta := get_process_delta_time()
		rain_amount = move_toward(rain_amount, 1.0, delta * 0.1)
		_apply_fog_towards_rain(delta)
		if rain_sounds:
			rain_sounds.volume = rain_amount * 0.7
		await get_tree().process_frame
	while _rain_running and rain_amount >= 1.0:
		await get_tree().create_timer(100.0).timeout
		fill_raincatchers("Water")
		if thunder_sounds:
			thunder_sounds.play()
	_rain_running = false
	is_raining = false


# C# StopRainRoutine() coroutine: ramp back to dry.
func _stop_rain_routine() -> void:
	_stopping = true
	while _stopping and rain_amount > 0.0:
		var delta := get_process_delta_time()
		rain_amount = move_toward(rain_amount, 0.0, delta * 0.1)
		_apply_fog_towards_clear(delta)
		if rain_sounds:
			rain_sounds.volume = rain_amount * 0.7
		if rain:
			rain.emitting = false
		await get_tree().process_frame
	if rain_sounds:
		rain_sounds.playing = false
	if thunder_sounds:
		thunder_sounds.playing = false
	_stopping = false


func stop_rain() -> void:
	# C# StopRain: photonView.IsMine is always true in the Godot port.
	_rain_running = false
	_stopping = false
	_stop_rain_routine.call()


func randomly_rain(chance: float) -> void:
	if randf() < chance:
		_stopping = false
		if rain:
			rain.emitting = true  # C# rain.SendEvent("Fire")
		_rain_routine.call()
	else:
		stop_rain()


# C# FillRaincatchers is an empty stub in the original.
func fill_raincatchers(_reagent: String) -> void:
	pass


func _apply_fog_towards_rain(delta: float) -> void:
	if _environment == null:
		return
	_environment.fog_density = move_toward(_environment.fog_density, fog_range_when_raining, delta * 0.1)
	_environment.fog_light_color = _environment.fog_light_color.lerp(fog_color_when_raining, delta * 0.1)


func _apply_fog_towards_clear(delta: float) -> void:
	if _environment == null:
		return
	_environment.fog_density = move_toward(_environment.fog_density, orig_fog_range, delta * 0.1)
	_environment.fog_light_color = _environment.fog_light_color.lerp(orig_fog_color, delta * 0.1)


func _get_camera() -> Camera3D:
	if cached_camera != null and is_instance_valid(cached_camera):
		return cached_camera
	cached_camera = get_viewport().get_camera_3d()
	return cached_camera


func _find_environment() -> Environment:
	if not is_inside_tree():
		return null
	var env := get_node_or_null("/root/WorldEnvironment")
	if env is WorldEnvironment:
		return env.environment
	var root := get_tree().current_scene
	if root:
		var found := root.find_child("WorldEnvironment", true, false)
		if found is WorldEnvironment:
			return found.environment
	return null


func _set_skybox_param(param: String, value: float) -> void:
	if skybox_material and skybox_material.has_shader_parameter(param):
		skybox_material.set_shader_parameter(param, value)


# ----- C# ISavable -----
func save(node: Dictionary = {}) -> void:
	node["rainAmount"] = rain_amount

func load(data: Dictionary = {}) -> void:
	if data.has("rainAmount"):
		rain_amount = float(data["rainAmount"])
