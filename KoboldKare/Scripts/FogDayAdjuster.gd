extends Node3D
# FogDayAdjuster - adjusts fog based on day/night cycle.
# Ported from Unity's FogDayAdjuster.cs

@export var environment_path: NodePath
@export var attenuation_curve: Curve
@export var color_gradient: Gradient

var environment: Environment
var day_night_cycle: Node

func _ready():
	# Get the environment node
	if environment_path:
		var env_node := get_node(environment_path) as WorldEnvironment
		environment = env_node.environment if env_node else null
		if environment:
			environment = environment.environment
	else:
		# Try to find a WorldEnvironment in the scene
		var world_env = get_node_or_null("/root/WorldEnvironment")
		if world_env:
			environment = world_env.environment
	
	# Get the DayNightCycle singleton (autoload)
	if Engine.has_singleton("DayNightCycle"):
		day_night_cycle = Engine.get_singleton("DayNightCycle")
	else:
		# Try to find it in the scene tree
		day_night_cycle = get_node_or_null("/root/DayNightCycle")

func _process(delta):
	if not environment or not day_night_cycle:
		return
	
	# Get time01 from DayNightCycle (0 to 1)
	var time01 = day_night_cycle.time01
	
	# Evaluate attenuation curve for fog density
	var fog_density = 0.0
	if attenuation_curve:
		fog_density = attenuation_curve.sample(time01)
	
	# Evaluate color gradient for fog color
	var fog_color = Color.WHITE
	if color_gradient:
		fog_color = color_gradient.sample(time01)
	
	# Apply to environment
	environment.fog_enabled = true
	environment.fog_density = fog_density
	environment.fog_light_color = fog_color
	environment.fog_light_energy = 1.0
