extends Enemy
class_name ReagentHunterAI

@export var target_fluids_desired : float = 0.0
@export var midnight_event : GameEventGeneric
@export var night_event : GameEventGeneric

var grc : GenericReagentContainer
var tracking_ai : KoboldSeeker

func _ready() -> void:
    # Assume the required nodes are children of this node or its parent.
    grc = get_node_or_null("GenericReagentContainer")
    if grc == null:
        grc = get_parent().get_node_or_null("GenericReagentContainer")
    
    tracking_ai = get_node_or_null("KoboldSeeker")
    if tracking_ai == null:
        tracking_ai = get_parent().get_node_or_null("KoboldSeeker")