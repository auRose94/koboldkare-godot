class_name PhotonGameobjectReference

@export var game_object: Resource
@export var optional_database: Resource


# @get("photon_name")
var photon_name: String
func get_photon_name() -> String:
    if game_object != null:
        return game_object.get("global_id") if game_object is Object else ""

    elif optional_database != null:
        return "default"
    return "" 


func get_optional_database() -> Resource:
    return optional_database