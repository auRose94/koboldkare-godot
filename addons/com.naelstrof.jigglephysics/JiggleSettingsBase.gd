class_name JiggleSettingsBase
extends Resource

func get_data() -> JiggleSettingsData:
	return JiggleSettingsData.new()

func get_radius(_normalized_index: float) -> float:
	return 0.0