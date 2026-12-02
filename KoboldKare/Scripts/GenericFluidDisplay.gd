extends Node3D
# GenericFluidDisplay.gd
# Ported from Unity's GenericFluidDisplay.cs

@export var container: Node = null
@export var target_renderer: MeshInstance3D = null
@export var target_transform: Node3D = null
@export var scale_direction: Vector3 = Vector3.UP

func _ready():
	# Make scale_direction absolute
	scale_direction = Vector3(abs(scale_direction.x), abs(scale_direction.y), abs(scale_direction.z))
	
	if container:
		# Connect to the container's changed signal (assumed to be named "changed")
		if container.has_signal("changed"):
			container.changed.connect(_on_changed)
		# Initial update
		_on_changed(container.get_contents(), container.InjectType.VACUUM)

func _exit_tree():
	if container and container.has_signal("changed"):
		container.changed.disconnect(_on_changed)

func _on_changed(contents, inject_type):
	# Update material color
	if target_renderer:
		var color = contents.get_color()
		# Loop over all surface materials
		for i in range(target_renderer.get_surface_override_material_count()):
			var mat = target_renderer.get_surface_override_material(i)
			if mat:
				mat.albedo_color = color
	
	# Update scale
	if target_transform and container:
		var volume_ratio = container.volume / container.max_volume
		var new_scale = (Vector3.ONE - scale_direction) + (scale_direction * volume_ratio)
		target_transform.scale = new_scale
