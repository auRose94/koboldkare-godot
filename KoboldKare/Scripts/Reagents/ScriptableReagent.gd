extends Resource
class_name ScriptableReagent

## Ported from Unity ScriptableReagent.cs. `resource_name` carries the Unity
## asset name (e.g. "EggplantJuice") — it is the Database key that determines
## the reagent's byte id (alphabetical index, see ReagentDatabase.get_id).

@export var localized_name: String = ""
@export var color: Color = Color(1, 0.5, 0.2)
@export var emission: Color = Color(0.2, 0.2, 0.3)
@export var value: float = 1.0
@export var metabolization_half_life: float = 0.0
@export var cleaning_agent: bool = false
@export var calories: float = 0.0
@export var reagent_consumption_event: Resource = null

func get_key() -> String:
	return resource_name

func get_reagent(volume: float) -> Dictionary:
	return {"id": ReagentDatabase.get_id(self), "volume": volume}

func get_id() -> int:
	return ReagentDatabase.get_id(self)

func get_metabolization_half_life() -> float:
	return metabolization_half_life

func is_cleaning_agent() -> bool:
	return cleaning_agent

func is_cooking() -> bool:
	return false

func is_making_baby() -> bool:
	return false

func get_calories() -> float:
	return calories

func get_contributing_color() -> Color:
	return color

func get_value() -> float:
	return value

func get_consumption_event() -> Resource:
	return reagent_consumption_event

func validate() -> void:
	if reagent_consumption_event != null and reagent_consumption_event.has_method("on_validate"):
		reagent_consumption_event.on_validate()
