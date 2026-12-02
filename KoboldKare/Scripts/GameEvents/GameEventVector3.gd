extends Resource
class_name GameEventVector3

signal raised(value: Vector3)

func raise(value: Vector3) -> void:
	raised.emit(value)
