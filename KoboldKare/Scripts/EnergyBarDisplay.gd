extends Node3D

# Exported references to the bar and container meshes
@export var energy_bar: MeshInstance3D
@export var energy_bar_container: MeshInstance3D
@export var bounce_curve: Curve

# Internal state
var desired_value: float = 0.0
var desired_max_value: float = 0.0
var current_value: float = 0.0
var current_max_value: float = 0.0
var animating: bool = false
var state: String = "hidden"  # "hidden", "animating", "fading"
var animation_time: float = 0.0
var fade_time: float = 0.0
var wait_time: float = 0.0

# Reference to the Kobold node (assumed to be a parent)
var kobold: Node = null

# Shader parameter names (matching the original)
const VALUE_PARAM = "_Value"
const MAX_VALUE_PARAM = "_MaxValue"
const INTENSITY_PARAM = "intensity"
const COLOR_PARAM = "_Color"
const BASE_COLOR_PARAM = "_BaseColor"

func _ready():
	# Find the Kobold in the parent hierarchy
	kobold = get_parent()
	if kobold == null or not kobold.has_method("get_energy"):
		push_error("EnergyBarDisplay: Parent node must be a Kobold with get_energy() and get_max_energy()")
		return
	
	# Connect to the energy_changed signal (assuming it exists)
	if kobold.has_signal("energy_changed"):
		kobold.connect("energy_changed", Callable(self, "_on_energy_changed"))
	else:
		push_warning("EnergyBarDisplay: Kobold does not have energy_changed signal")
	
	# Initialize with zero alpha
	_set_alpha(0.0)
	
	# Initial update
	_on_energy_changed(kobold.get_energy(), kobold.get_max_energy())

func _exit_tree():
	if kobold != null and kobold.has_signal("energy_changed"):
		kobold.disconnect("energy_changed", Callable(self, "_on_energy_changed"))

func _process(delta):
	match state:
		"animating":
			animation_time += delta
			var duration = 2.0
			if animation_time >= duration:
				animation_time = duration
				# Final values
				current_value = desired_value
				current_max_value = desired_max_value
				_update_bar()
				# Start waiting phase
				state = "waiting"
				wait_time = 0.0
			else:
				var t = animation_time / duration
				var sample = bounce_curve.sample(t) if bounce_curve else t
				current_value = lerp(current_value, desired_value, sample)
				current_max_value = lerp(current_max_value, desired_max_value, sample)
				_update_bar()
		"waiting":
			wait_time += delta
			if wait_time >= 3.0:
				state = "fading"
				fade_time = 0.0
		"fading":
			fade_time += delta
			var fade_duration = 1.0
			if fade_time >= fade_duration:
				fade_time = fade_duration
				# Set alpha to 0 and hide
				_set_alpha(0.0)
				_visible(false)
				state = "hidden"
			else:
				var t = fade_time / fade_duration
				_set_alpha(1.0 - t)

func _on_energy_changed(value: float, max_value: float):
	if abs(desired_value - value) < 0.01 and abs(desired_max_value - max_value) < 0.01:
		return
	
	desired_value = value
	desired_max_value = max_value
	
	if not animating:
		# Start animation from current values
		animating = true
		state = "animating"
		animation_time = 0.0
		_visible(true)
		_set_alpha(1.0)
		# Ensure current values are set to the current material values (or stored)
		# We'll use the stored current values
		_update_bar()

func _update_bar():
	# Update scale based on max value
	scale = Vector3(current_max_value * 0.5, 0.25, 0.25)
	# Update shader parameters
	if energy_bar:
		energy_bar.material_override.set_shader_parameter(INTENSITY_PARAM, current_value)
		energy_bar.material_override.set_shader_parameter(MAX_VALUE_PARAM, current_max_value)
	if energy_bar_container:
		energy_bar_container.material_override.set_shader_parameter(MAX_VALUE_PARAM, current_max_value)

func _set_alpha(alpha: float):
	if energy_bar:
		var mat = energy_bar.material_override
		if mat:
			var color = mat.get_shader_parameter(COLOR_PARAM) as Color
			color.a = alpha
			mat.set_shader_parameter(COLOR_PARAM, color)
	if energy_bar_container:
		var mat = energy_bar_container.material_override
		if mat:
			var color = mat.get_shader_parameter(BASE_COLOR_PARAM) as Color
			color.a = alpha
			mat.set_shader_parameter(BASE_COLOR_PARAM, color)

func _visible(vis: bool):
	if energy_bar:
		energy_bar.visible = vis
	if energy_bar_container:
		energy_bar_container.visible = vis
