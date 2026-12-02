@tool
## Kodot Prefab Importer — EditorPlugin entry point.
##
## Wires an EditorImportPlugin that re-processes character/prefab .glb files after
## import. Steps per source asset:
##   - Mark mesh instances under a skinned root as belonging to a Skeleton3D
##   - Rebind materials from `res://resources/materials/manifest.json`
##   - Register the resulting .tscn as the canonical replacement for the .glb
##
## This replaces the Unity editor's "Apply prefab materials from scriptable objects"
## workflow with a one-shot import-time pass.

extends EditorPlugin

const PrefabImportPlugin := preload("res://addons/kodot_prefab_importer/prefab_import_plugin.gd")

var _importer: EditorImportPlugin

func _enter_tree() -> void:
	_importer = PrefabImportPlugin.new()
	add_import_plugin(_importer)
	print("[KodotPrefabImporter] registered.")

func _exit_tree() -> void:
	if _importer != null:
		remove_import_plugin(_importer)
		_importer = null
