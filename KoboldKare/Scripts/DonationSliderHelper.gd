extends Node

# Converted from Unity's DonationSliderHelper.cs
# Uses a Label node instead of TextMeshProUGUI

@export var label: Label

func update_text(val: float) -> void:
	if label:
		label.text = str(val)
