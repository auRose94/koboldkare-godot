extends Control
class_name EquipmentUIDisplay

# Exported UI references
@export var target_display: Node3D
@export var none_string: String = ""
@export var detail_description: Label
@export var detail_title: Label
@export var none_sprite: Texture2D
@export var detailed_display: TextureRect
@export var inventory_ui_prefab: PackedScene
@export var slots: Array[Dictionary] = []  # Each dict: {target_image: TextureRect, default_sprite: Texture2D, container_image: TextureRect, slot: Equipment.EquipmentSlot, equipped: Equipment}

# Internal state
var inventory: KoboldInventory
var spawned_ui: Array[Node] = []

func _ready():
	# Set up click events for each slot
	for slot in slots:
		var target_image: TextureRect = slot["target_image"]
		if target_image:
			target_image.gui_input.connect(_on_slot_gui_input.bind(slot))

func _enter_tree():
	# Try to find player and inventory
	var kobold = _find_player_kobold()
	if kobold == null:
		return
	inventory = kobold.get_node("KoboldInventory") as KoboldInventory
	if inventory:
		inventory.equipment_changed.connect(_update_display)
		_update_display(inventory.get_all_equipment())
	# Deferred input subscription
	call_deferred("_subscribe_input")

func _exit_tree():
	if inventory:
		inventory.equipment_changed.disconnect(_update_display)
	_unsubscribe_input()

func _find_player_kobold() -> Node:
	# Simplified: assume a global singleton or player group
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		return players[0]
	return null

func _subscribe_input():
	# Connect to input actions (e.g., UI cancel)
	var cancel_action = InputMap.action_get_events("ui_cancel")
	if cancel_action.size() > 0:
		# Use _unhandled_input or connect to a signal
		pass

func _unsubscribe_input():
	pass

func _on_slot_gui_input(event: InputEvent, slot: Dictionary):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_display_detail(slot.get("equipped", null))

func _display_detail(equipment: Equipment):
	if equipment == null:
		detailed_display.texture = none_sprite
		detail_description.text = none_string
		detail_title.text = none_string
	else:
		detailed_display.texture = equipment.sprite
		detail_description.text = equipment.localized_description
		detail_title.text = equipment.localized_name

func _update_display(equipment_list: Array):
	# Clear previous UI
	for ui in spawned_ui:
		ui.queue_free()
	spawned_ui.clear()

	# Reset slots
	for slot in slots:
		slot["container_image"].color = Color.WHITE
		slot["target_image"].texture = slot["default_sprite"]
		slot["target_image"].modulate = Color(0.5, 0.5, 0.8, 0.25)
		slot["equipped"] = null

	# Assign equipment to slots
	for equipment in equipment_list:
		var slot = _find_slot_for_equipment(equipment)
		if slot:
			slot["equipped"] = equipment
			slot["target_image"].texture = equipment.sprite
			slot["target_image"].modulate = Color.WHITE

func _find_slot_for_equipment(equipment: Equipment) -> Dictionary:
	for slot in slots:
		if slot["slot"] == equipment.slot:
			return slot
	return {}

func _on_cancel():
	# Close menu if in equipment mode
	call_deferred("_close_menu")

func _close_menu():
	if MainMenu.get_current_mode() == MainMenu.MainMenuMode.EQUIPMENT:
		MainMenu.show_menu_static(MainMenu.MainMenuMode.NONE)
