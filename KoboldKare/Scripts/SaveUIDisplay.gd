extends Node

@export var target_panel: Node3D
@export var save_prefab: PackedScene
@export var no_saves_text: Node

@export var save_checkmark: CanvasGroup
@export var create_new_save_button: Button

var save_list: Array[Node] = []
var slot: Node = null


func _ready():
	# Connect the button logic here, replacing C# event handlers
	create_new_save_button.connect("pressed", Callable(self, "_on_create_new_save_button_pressed"))

@onready var save_slot: Node = get_node("../SaveSlot")


func _enter_tree():
	refresh_ui()

# Called when the game scene is loaded/changed
func _process(_delta):
	pass
	# Implement Update() logic based on the provided Unity C# source

## Refreshes UI list of saves
func refresh_ui():
	# Clear existing save slots
	for item in save_list:
		item.queue_free()

	var current_save_data: Array = SaveManager.instance.get_save_datas() if SaveManager.instance != null else []

	if not current_save_data.is_empty():
		pass  # set_no_saves_text(false)
		# Iterate through all saved games and create new save slots
		for data in current_save_data:
			var new_save_item = get_node("SaveSlot").instantiate()
			add_child(new_save_item)
			slot.initialize(self, data)
			save_list.append(new_save_item)

		# Select the first available save slot on load
		if save_list.size() > 0:
			$SaveSlotContainer/SelectSaveButton.select()


	else: # If we don't have any saves, show the text/image that tells user we ain't got none.
		pass  # set_no_saves_text(true)

# Generates a unique name for save files based on system time
func _on_create_new_save_button_pressed(_confirm: bool = true):
	var default_save_name : StringName = ""
	if !_confirm:
		default_save_name = "KoboldKareSave"

	# Generate a unique name based on current UTC time if not provided
	if default_save_name == "":
		var now := Time.get_datetime_dict_from_system()
		var unix_time : int = int(Time.get_unix_time_from_datetime_dict(now))
		default_save_name = StringName(str(unix_time))

	# Create the default save data and immediately persist it
	var save_game_data: SaveData = SaveManager.instance.create_default_save() if SaveManager.instance != null else null
	pass  # save stubbed

	pass  # set_no_saves_text(false)
	await create_new_save_button.call_deferred("show")
	await _fade_group(save_checkmark)

func _on_new_save_done():
	refresh_ui()


## Fades out a CanvasGroup over time
func _fade_group(group: CanvasGroup):
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.tween_property(group, "modulate", Color(0), 1.0).finished