extends Node
## VFX Box Binder - Godot 4 port
## Binds a BoxCollider's center and size to shader uniforms on a material.
## Attach this to a node with a CollisionShape3D and set the material property.

@export var property_name: String = "Box"
@export var box_collider: CollisionShape3D
@export var target_material: ShaderMaterial

var _box_center_uniform: String
var _box_size_uniform: String

func _ready() -> void:
	_update_sub_properties()
	# If we have a material and collider, we can set initial values.
	if box_collider and target_material:
		_update_binding()

func _process(_delta: float) -> void:
	# Update every frame to keep in sync.
	if box_collider and target_material:
		_update_binding()

func _update_sub_properties() -> void:
	_box_center_uniform = property_name + "_center"
	_box_size_uniform = property_name + "_size"

func _update_binding() -> void:
	if not box_collider or not target_material:
		return
	# Get the box shape (must be BoxShape3D)
	var shape = box_collider.shape
	if shape is BoxShape3D:
		var center: Vector3 = box_collider.global_transform * box_collider.position
		var size: Vector3 = shape.size
		target_material.set_shader_parameter(_box_center_uniform, center)
		target_material.set_shader_parameter(_box_size_uniform, size)
	else:
		push_warning("VFXBoxBinder: CollisionShape3D does not have a BoxShape3D shape.")

func is_valid() -> bool:
	return box_collider != null and target_material != null and target_material.has_shader_parameter(_box_center_uniform) and target_material.has_shader_parameter(_box_size_uniform)

func _notification(what: int) -> void:
	# Handle editor updates
	if what == NOTIFICATION_EDITOR_PRE_SAVE or what == NOTIFICATION_EDITOR_POST_SAVE:
		_update_sub_properties()