extends Node
class_name InputOptions

var instance: InputOptions = null

func _ready() -> void:
	if instance == null:
		instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

func save_controls() -> void:
	pass

func save() -> void:
	pass

func load_controls() -> void:
	pass

func needs_upgrade() -> bool:
	return false

func perform_upgrade() -> void:
	pass
