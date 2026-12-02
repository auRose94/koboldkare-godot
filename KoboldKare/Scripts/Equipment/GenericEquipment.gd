extends Area3D
class_name GenericEquipment

# Equipment identifier (e.g., item name or resource path)
var represented_equipment: String
# Sprite shown in UI
var display_sprite: Texture2D
# Kobold attempting to equip (used in network handshake, simplified here)
var trying_to_equip: Node = null
# Whether to equip on touch
var equip_on_touch: bool = false

func _ready():
	# Connect the body_entered signal to our handler
	body_entered.connect(_on_body_entered)

# Trigger equip on touch for a duration
func trigger_attach_on_touch(duration: float) -> void:
	equip_on_touch = true
	await get_tree().create_timer(duration).timeout
	equip_on_touch = false

# Get the sprite for display (used by UI)
func get_sprite(kobold: Node) -> Texture2D:
	return display_sprite

# Called when the player uses this equipment
func local_use(kobold: Node) -> void:
	equip(kobold)

# Equip the equipment with the given kobold
func equip(kobold: Node) -> void:
	if kobold == null:
		return
	# In single-player, we directly equip
	var inventory = kobold.get_node_or_null("KoboldInventory")
	if inventory == null:
		# Try to find it as a child
		inventory = kobold.find_child("KoboldInventory", true, false)
	if inventory != null:
		inventory.pickup_equipment(represented_equipment, self)
		queue_free()
	else:
		push_warning("KoboldInventory not found on kobold")

# Called when a body enters the area
func _on_body_entered(body: Node) -> void:
	if not equip_on_touch:
		return
	# Try to get the Kobold component from the body or its children
	var kobold = body.get_node_or_null("Kobold")
	if kobold == null:
		kobold = body.find_child("Kobold", true, false)
	if kobold != null:
		equip(kobold)
		equip_on_touch = false
