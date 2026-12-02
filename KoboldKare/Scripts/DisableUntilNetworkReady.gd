extends Control

# This script replaces the Unity DisableUntilNetworkReady MonoBehaviour.
# In the original, it disabled a UI element until the network was ready.
# Since this is a single-player Godot port, we assume the network is always ready.
# The structure is kept for future network integration.

var network_ready := true

func _ready():
	_update_interactable()

func _update_interactable():
	if has_method("set_disabled"):
		call("set_disabled", not network_ready)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if network_ready else Control.MOUSE_FILTER_STOP
