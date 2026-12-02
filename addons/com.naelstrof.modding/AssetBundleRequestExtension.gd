## Ported Unity->Godot stub for AssetBundleRequestExtension.
## Stub: compiles clean; behavior TODO.

class_name AssetBundleRequestExtension
extends RefCounted

var asset_path: String = ""
var is_done: bool = false

func _init(path: String = "") -> void:
	asset_path = path