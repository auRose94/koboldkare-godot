# GameEventSanitizer.gd
extends Node

class_name GameEventSanitizer

# Placeholder response types
class SanResponse: pass
class SanPlayAudioSource extends SanResponse:
	var target : AudioStreamPlayer3D = null
class SanVideoPlay extends SanResponse:
	var target: Node = null
class SanVideoStop extends SanResponse:
	var target: Node = null
class SanVideoPause extends SanResponse:
	var target: Node = null
class SanInputFieldActivate extends SanResponse:
	var target : LineEdit = null
class SanInputFieldDeactivate extends SanResponse:
	var target : LineEdit = null

# Editor only sanitization (no-op in exported builds)
func sanitize_editor(event_name: String, response_list_name: String, owner: Node) -> void:
	if Engine.is_editor_hint():
		# In Godot the editor scripting API differs from Unity.
		# This function is a placeholder to illustrate where
		# event listener sanitization would occur in an editor plugin.
		print("SanitizeEditor called for %s on %s" % [event_name, owner.name])
	else:
		pass

# Runtime sanitization (simplified)
func sanitize_runtime(e: Signal, responses: Array, owner: Node) -> void:
	for conn in e.get_connections():
		if conn == null:
			continue
		var method_name: String = conn.get("callable", Callable()).get_method()
		var target: Object = conn.get("callable", Callable()).get_object()
		var response : GameEventResponse = _try_convert_listener(method_name, target, owner)
		if response != null:
			responses.append(response)

func _try_convert_listener(method_name: String, target: Object, owner: Node) -> GameEventResponse:
	match [method_name, target]:
		["Play", AudioStreamPlayer3D]:
			var resp = GameEventResponsePlayAudioSource.new()
			resp.target = target
			return resp
		["Play", VideoStreamPlayer]:
			var resp = GameEventResponseVideoPlayerPlay.new()
			resp.target = target
			return resp
		["Stop", VideoStreamPlayer]:
			var resp = GameEventResponseVideoPlayerStop.new()
			resp.target = target
			return resp
		["Pause", VideoStreamPlayer]:
			var resp = GameEventResponseVideoPlayerPause.new()
			resp.target = target
			return resp
		["ActivateInputField", LineEdit]:
			var resp = GameEventResponseInputFieldActivate.new()
			resp.target = target
			return resp
		["DeactivateInputField", LineEdit]:
			var resp = GameEventResponseInputFieldDeactivate.new()
			resp.target = target
			return resp
		_:
			push_error("No sanitization rule for method %s on %s" % [method_name, target.get_class()])
			return null