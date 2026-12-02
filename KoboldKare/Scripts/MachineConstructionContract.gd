extends ConstructionContract
class_name MachineConstructionContract

# Original Unity script: MachineConstructionContract.cs
# Ported to Godot 4 GDScript.
# Photon network layer removed; single-player only.

@export var machines: Array[UsableMachine]

func get_machines() -> Array[UsableMachine]:
	return machines

func _set_state(purchased: bool) -> void:
	super._set_state(purchased)
	for machine in machines:
		# Network check removed; always apply state locally.
		machine.set_constructed(purchased)

func force_state(purchased: bool) -> void:
	_set_state(purchased)
