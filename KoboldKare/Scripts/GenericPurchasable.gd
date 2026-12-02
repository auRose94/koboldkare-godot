extends Area3D
class_name GenericPurchasable

# Exported variables (inspector)
@export var spawn: PackedScene
@export var price: float = 0.0
@export var display_sprite: Texture2D
@export var display_shader: Shader
@export var purchase_sound: AudioStream
@export var floater: Node3D  # MoneyFloater node

# Internal state
var display: Node3D = null
var source: AudioStreamPlayer
var purchasable_name: String = ""
var in_stock: bool:
	get:
		return display != null and display.visible

func _ready():
	# Setup audio source
	source = AudioStreamPlayer.new()
	add_child(source)
	source.stream = purchase_sound
	# If we have a spawn prefab, swap to it
	if spawn != null:
		swap_to(spawn.resource_path)

func get_sprite(k) -> Texture2D:
	return display_sprite

static func generate_display(target_prefab: PackedScene, display_shader: Shader, parent: Node3D) -> Node3D:
	var new_display = Node3D.new()
	new_display.name = "Display"
	parent.add_child(new_display)
	new_display.position = Vector3.ZERO
	new_display.rotation = Vector3.ZERO

	var instance = target_prefab.instantiate()
	new_display.add_child(instance)
	instance.position = Vector3.ZERO
	instance.rotation = Vector3.ZERO

	# Traverse all MeshInstance3D children and apply shader material
	for mesh_instance in instance.find_children("*", "MeshInstance3D", true, false):
		var mat = ShaderMaterial.new()
		mat.shader = display_shader
		mesh_instance.material_override = mat

	return new_display

func swap_to(target_purchasable: String):
	if purchasable_name == target_purchasable or target_purchasable.is_empty():
		return
	if display != null:
		display.queue_free()
	purchasable_name = target_purchasable
	var target_prefab = load(target_purchasable) as PackedScene
	if target_prefab == null:
		push_error("Failed to load purchasable: " + target_purchasable)
		return
	display = generate_display(target_prefab, display_shader, self)
	# Compute bounds for floater (simplified: use display's AABB)
	var bounds = AABB()
	for child in display.get_children():
		if child is MeshInstance3D:
			bounds = bounds.merge(child.get_aabb())
	if floater != null:
		floater.set_bounds(bounds)
		floater.set_text(str(price))
	display.visible = true

func on_restock():
	swap_to(spawn.resource_path)
	if display != null and not display.visible:
		display.visible = true
		if floater != null:
			floater.visible = true

func local_use(k):
	# Charge money and trigger use
	if k != null and k.has_method("charge_money"):
		k.charge_money(price)
	use()

func can_use(k) -> bool:
	return (display != null and display.visible) and (k == null or (k.has_method("has_money") and k.has_money(price)))

func use():
	if purchase_sound != null:
		source.stream = purchase_sound
		source.play()
	if floater != null:
		floater.visible = false
	if display != null:
		display.visible = false
	# Spawn the actual purchasable object
	if spawn != null and not purchasable_name.is_empty():
		var obj = spawn.instantiate()
		get_parent().add_child(obj)
		obj.global_position = global_position
		obj.global_rotation = Vector3.ZERO
	# Start restock timer
	_restock()

func _restock():
	await get_tree().create_timer(30.0).timeout
	on_restock()

func save() -> Dictionary:
	return {
		"in_stock": in_stock,
		"purchasable": purchasable_name
	}

func load_data(data: Dictionary):
	if data.has("in_stock"):
		if display != null:
			display.visible = data["in_stock"]
	if data.has("purchasable"):
		swap_to(data["purchasable"])
	else:
		swap_to(spawn.resource_path)
