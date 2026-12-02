extends Node

@export var text: Label # Replacing TMPro_Text with Godot's standard UI control

func _ready():
	# Unity: ObjectiveManager.AddObjectiveSwappedListener(this); refresh text.
	var objective_manager = ObjectiveManager.instance
	if objective_manager != null:
		objective_manager.objective_swapped.connect(_on_objective_swapped)
		text.text = "%s" % objective_manager.stars


func _exit_tree():
	# Godot signal connections die with the node; no explicit removal needed
	# (Unity needed RemoveObjectiveSwappedListener).
	pass


func _on_objective_swapped(obj: DragonMailObjective):
	var objective_manager = ObjectiveManager.instance
	if objective_manager != null and text != null:
		text.text = "%s" % objective_manager.stars
