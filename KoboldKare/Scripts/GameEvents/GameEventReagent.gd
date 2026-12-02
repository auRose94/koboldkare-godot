extends Resource
class_name GameEventReagent

## Emits a signal when a reagent event occurs.
## This replaces the Unity ScriptableObject GameEventReagent.
signal raised(reagent)

func raise_event(reagent: Resource) -> void:
	raised.emit(reagent)
