extends Node3D
class_name SphereFluidDisplay

## Sphere Fluid Display (SphereFluidDisplay)
## Simulates fluid behavior within a container using spring/damping forces.
# Requires the parent node to be part of a Physics body simulation setup.
## @export
@export var p_container: GenericReagentContainer # The source/destination container
@export var p_body: CharacterBody3D # The physical body being simulated
@export var spring: float = 50.0 # Restoring force (spring constant)
@export var damping: float = 0.0 # Force opposing current velocity (drag coefficient)

# Used for rendering the fluid effect in the shader material.
@export var p_renderer: ShaderMaterial

var v_current_velocity: Vector3 = Vector3.ZERO

# Internal state tracking
var _position: Vector3 = Vector3.UP


func get_internal_container() -> GenericReagentContainer:
	return p_container

func _ready():
	if p_container and set_container(p_container):
		self.connect("changed", Callable(self, "_on_contained_reagent_change").bind(get_internal_container()))

# Called every physics frame
func _physics_process(delta: float) -> void:
	var gravity: Vector3 = Vector3.DOWN * 9.8
	var normal: Vector3 = p_body.linear_velocity - gravity
	var wanted_normal: Vector3 = p_body.global_transform.basis.inverse() * normal.normalized()
	v_current_velocity += ((wanted_normal - _position) * spring - (v_current_velocity * damping)) * delta
	_position = (_position + v_current_velocity * delta).normalized()
	p_renderer.material.set("_PlaneNormal", _position)

func set_container(new_container: GenericReagentContainer):
	if new_container != null and p_container == null:
		p_container = new_container
	else:
		return

# Called when the contained reagent changes
func _on_contained_reagent_change(_contents: ReagentContents, inject_type: GenericReagentContainer.InjectType) -> void:
	if p_renderer == null or p_renderer.material == null: return

	p_renderer.material.set("_Color", p_container.get_contents().get_color())
	# The original code calculates the float parameter based on the volume vs max capacity.
	var set_value: float = 0.0
	if p_container.has_contents():
		p_renderer.material.set("_Position", p_container.get_contents().volume / p_container.get_max_capacity())