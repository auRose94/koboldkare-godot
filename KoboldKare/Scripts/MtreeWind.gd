extends Node3D
class_name MtreeWind

## MtreeWind - Godot 4 port of Unity's MtreeWind script.
## Controls wind shader parameters globally for tree/billboard shaders.

@export var wind_zone: Node3D = null
@export var wind_strength: float = 0.0
@export var wind_direction: float = 0.0
@export var wind_pulse: float = 0.0
@export var wind_turbulence: float = 0.0
@export_range(0.0, 1.0) var wind_randomness: float = 1.0
@export var billboard_wind: bool = false
@export_range(0.0, 1.0) var billboard_wind_influence: float = 0.5

# Cached values to detect changes
var _last_strength: float = 0.0
var _last_direction: float = 0.0
var _last_pulse: float = 0.0
var _last_turbulence: float = 0.0
var _last_zone_strength: float = 0.0
var _last_zone_direction: float = 0.0
var _last_zone_pulse: float = 0.0
var _last_zone_turbulence: float = 0.0

func _ready() -> void:
	# Initialize shader parameters
	_update_wind()

func _process(_delta: float) -> void:
	# Check if any wind parameters changed and update if needed
	var zone_strength = 0.0
	var zone_direction = 0.0
	var zone_pulse = 0.0
	var zone_turbulence = 0.0
	if wind_zone:
		zone_strength = wind_zone.get("wind_main") if wind_zone.get("wind_main") != null else 0.0
		zone_direction = wind_zone.rotation.y
		zone_pulse = wind_zone.get("wind_pulse_frequency") if wind_zone.get("wind_pulse_frequency") != null else 0.0
		zone_turbulence = wind_zone.get("wind_turbulence") if wind_zone.get("wind_turbulence") != null else 0.0
	if _last_strength != wind_strength or \
		_last_direction != wind_direction or \
		_last_pulse != wind_pulse or \
		_last_turbulence != wind_turbulence or \
		_last_zone_strength != zone_strength or \
		_last_zone_direction != zone_direction or \
		_last_zone_pulse != zone_pulse or \
		_last_zone_turbulence != zone_turbulence:
		_update_wind()
		_last_strength = wind_strength
		_last_direction = wind_direction
		_last_pulse = wind_pulse
		_last_turbulence = wind_turbulence
		_last_zone_strength = zone_strength
		_last_zone_direction = zone_direction
		_last_zone_pulse = zone_pulse
		_last_zone_turbulence = zone_turbulence

func _update_wind() -> void:
	var effective_strength = wind_strength
	var effective_direction = wind_direction
	var effective_pulse = wind_pulse
	var effective_turbulence = wind_turbulence
	if wind_zone:
		effective_strength += wind_zone.get("wind_main") if wind_zone.get("wind_main") != null else 0.0
		effective_direction += wind_zone.rotation.y
		effective_pulse += wind_zone.get("wind_pulse_frequency") if wind_zone.get("wind_pulse_frequency") != null else 0.0
		effective_turbulence += wind_zone.get("wind_turbulence") if wind_zone.get("wind_turbulence") != null else 0.0
	# Set global shader parameters
	RenderingServer.global_shader_parameter_set("_WindStrength", effective_strength)
	RenderingServer.global_shader_parameter_set("_WindDirection", effective_direction)
	RenderingServer.global_shader_parameter_set("_WindPulse", effective_pulse)
	RenderingServer.global_shader_parameter_set("_WindTurbulence", effective_turbulence)
	RenderingServer.global_shader_parameter_set("_RandomWindOffset", wind_randomness)
	
	if billboard_wind:
		RenderingServer.global_shader_parameter_set("BillboardWindEnabled", 0)
		RenderingServer.global_shader_parameter_set("Billboard_WindStrength", billboard_wind_influence)
	else:
		RenderingServer.global_shader_parameter_set("BillboardWindEnabled", 1)

func reset_to_zero() -> void:
	wind_strength = 0.0
	wind_direction = 0.0
	wind_pulse = 0.0
	wind_turbulence = 0.0
	_update_wind()

func _exit_tree() -> void:
	reset_to_zero()