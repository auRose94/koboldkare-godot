extends Control

@export var energy_to_pixel: float = 30.0
@export var filled_bar: Control
@export var bar_background: Control
@export var bounce_curve: Curve

var target_kobold: Node
var target_width: float
var target_background_width: float
var start_width: float
var start_background_width: float
var running: bool = false
var tween: Tween

func _ready():
	# Find the Kobold in the parent hierarchy
	target_kobold = get_parent().find_child("Kobold", true, false) as Kobold
	if target_kobold == null:
		push_error("EnergyBarDisplayUI: No Kobold found in parent hierarchy")
		return
	
	# Connect to the energy_changed signal
	target_kobold.energy_changed.connect(_on_energy_changed)
	
	# Initialize the bar with current energy
	_on_energy_changed(target_kobold.get_energy(), target_kobold.get_max_energy())

func _exit_tree():
	if target_kobold != null:
		target_kobold.energy_changed.disconnect(_on_energy_changed)

func _finish_energy_lerp() -> void:
	pass

func _on_energy_changed(energy: float, max_energy: float) -> void:
	target_width = min(energy * energy_to_pixel, 3000.0)
	target_background_width = min(max_energy * energy_to_pixel, 3000.0)
	
	if not running:
		_start_energy_lerp()

func _start_energy_lerp() -> void:
	if tween and tween.is_running():
		tween.kill()
	
	start_width = filled_bar.size.x
	start_background_width = bar_background.size.x
	
	running = true
	tween = create_tween()
	tween.tween_method(_animate_energy, 0.0, 1.0, 1.0)
	tween.tween_callback(func(): _finish_energy_lerp())

func _animate_energy(t: float) -> void:
	var bounce_sample = bounce_curve.sample(t) if bounce_curve else t
	var new_width = lerpf(start_width, target_width, bounce_sample)
	var new_bg_width = lerpf(start_background_width, target_background_width, bounce_sample)
	
	filled_bar.size.x = maxf(new_width, 0.0)
	bar_background.size.x = maxf(new_bg_width, 0.0)

func _set_final_widths() -> void:
	filled_bar.size.x = target_width
	bar_background.size.x = target_background_width
	running = false
