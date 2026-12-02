extends Resource
class_name InteractableStationInfo

var user: Node = null
var station_type: String = ""

func is_occupied() -> bool:
	return user != null
