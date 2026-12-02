extends Resource
class_name StatusEffect
## StatusEffect — ported from C# StatusEffect.cs (ScriptableObject data resource).
## Stat modifiers (multiplier + additive), stacking, duration, and a static
## guid registry (C# availableStatuses / GetFromID).

class Statistic:
	var stat_type: Stat = null
	var multiplier: float = 1.0
	var add_amount: float = 0.0

	func _init(stat: Stat = null, mult: float = 1.0, add: float = 0.0) -> void:
		stat_type = stat
		multiplier = mult
		add_amount = add


@export var stat_display_prefab: PackedScene
@export var guid: int = 0
@export var sprite: Texture2D
@export var localized_name: String = ""
@export var localized_description: String = ""
@export var stacks: bool = false
@export var duration: float = INF
@export var statistics: Array = []

static var _available_statuses: Dictionary = {}


func _init() -> void:
	# C# OnEnable/OnValidate: register and make the guid unique.
	while _available_statuses.has(guid) and _available_statuses[guid] != self:
		guid += 1
	_on_initialize()


func _on_initialize() -> void:
	if guid not in _available_statuses:
		_available_statuses[guid] = self


func get_id() -> int:
	return guid


# C# GetFromID
static func get_from_id(id: int) -> StatusEffect:
	var status = _available_statuses.get(id)
	return status if status is StatusEffect else null


# C# OnTooltipDisplay text logic (UI-agnostic; the tooltip builder formats this).
func get_statistic_text(statistic: Statistic) -> String:
	var text := ""
	if statistic.add_amount > 0.0:
		text += " +" + str(statistic.add_amount)
	elif statistic.add_amount < 0.0:
		text += str(statistic.add_amount)
	if statistic.multiplier != 1.0:
		text += " x" + str(statistic.multiplier)
	return text
