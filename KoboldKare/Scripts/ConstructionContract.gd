extends Node3D
class_name ConstructionContract

# ConstructionContract - ported from Unity C# to Godot 4 GDScript
# Single-player version, networking omitted.

signal purchased(contract)

# Static listener list (C# `public static event ContractPurchasedAction purchasedEvent;`)
static var _purchased_listeners: Array[Callable] = []

static func add_purchased_listener(action: Callable) -> void:
	if action not in _purchased_listeners:
		_purchased_listeners.append(action)

static func remove_purchased_listener(action: Callable) -> void:
	_purchased_listeners.erase(action)

@export var display_texture: Texture2D
@export var cost: float
@export var floater: Node  # MoneyFloater node
@export var purchase_sound: AudioStream
@export var star_requirement: int = 1

var bought: bool = false

func _set_state(purchased: bool) -> void:
	pass

func _ready():
	# Compute combined AABB from all MeshInstance3D children
	var bound := AABB(global_position, Vector3.ONE)
	for child in get_children():
		if child is MeshInstance3D:
			var mesh_aabb: AABB = child.get_aabb()
			var global_aabb: AABB = AABB(child.global_position, mesh_aabb.size)
			bound = bound.merge(global_aabb)
	if floater:
		floater.call("set_bounds", bound)
		floater.call("set_text", str(cost))

func get_sprite(_kobold: Node) -> Texture2D:
	return display_texture

func can_use(kobold: Node) -> bool:
	if bought:
		return false
	var money_holder = kobold.get_node_or_null("MoneyHolder")
	if money_holder == null:
		return false
	var has_money: bool = money_holder.call("has_money", cost)
	var stars: int = ObjectiveManager.get_stars()
	var current_objective = ObjectiveManager.get_current_objective()
	return has_money and (stars > star_requirement or (stars == star_requirement and current_objective != null))

func set_state(purchased: bool) -> void:
	bought = purchased
	for child in get_children():
		if child != self:
			child.visible = not purchased
	# Also hide own mesh if present
	var own_mesh = get_node_or_null("MeshInstance3D")
	if own_mesh:
		own_mesh.visible = not purchased

func local_use(kobold: Node) -> void:
	var money_holder = kobold.get_node_or_null("MoneyHolder")
	if money_holder and money_holder.call("charge_money", cost):
		use()

func use() -> void:
	set_state(true)
	if purchase_sound:
		GameManager.spawn_audio_clip_in_world(purchase_sound, global_position)
	purchased.emit(self)
	for cb in _purchased_listeners.duplicate():
		cb.call(self)

func save() -> Dictionary:
	return {"bought": bought}

func load(data: Dictionary) -> void:
	bought = data.get("bought", false)
	set_state(bought)
