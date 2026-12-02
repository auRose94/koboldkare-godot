extends RefCounted
class_name PrefabDatabase

# PrefabDatabase — ported from the Unity Addressables-backed prefab registry.
# Holds a list of PrefabReferenceInfo entries (key -> PackedScene) and provides
# lookup, random selection, and key matching used by KoboldGenes / Kobold / cheats.

class PrefabReferenceInfo:
	var key: String
	var prefab: PackedScene
	var stub: Variant = null  # owning mod stub, if any

	func _init(p_key: String = "", p_prefab: PackedScene = null, p_stub = null) -> void:
		key = p_key
		prefab = p_prefab
		stub = p_stub

	func get_key() -> String:
		return key

	func get_prefab() -> PackedScene:
		return prefab

	func get_stub():
		return stub

	func get_represented_by_key(k: String) -> bool:
		return key == k

	func is_valid() -> bool:
		return prefab != null


static var _instance: PrefabDatabase = null

var entries: Array[PrefabReferenceInfo] = []

static func get_instance() -> PrefabDatabase:
	if _instance == null:
		_instance = PrefabDatabase.new()
	return _instance

func get_valid_prefab_reference_infos() -> Array[PrefabReferenceInfo]:
	var valid: Array[PrefabReferenceInfo] = []
	for info in entries:
		if info != null and info.is_valid():
			valid.append(info)
	return valid

func get_prefab_reference_infos() -> Array[PrefabReferenceInfo]:
	return entries

func register_prefab(info: RefCounted) -> void:
	if info is PrefabReferenceInfo:
		entries.append(info)
	elif info != null and "get_key" in info:
		# Tolerate duck-typed entries.
		var entry := PrefabReferenceInfo.new(str(info.get_key()), null)
		entries.append(entry)

func add_prefab(name: String, scene: PackedScene, stub = null) -> void:
	if scene == null:
		return
	for existing in entries:
		if existing.key == name:
			existing.prefab = scene
			return
	entries.append(PrefabReferenceInfo.new(name, scene, stub))

func remove_prefab(name: String, stub = null) -> void:
	for i in range(entries.size() - 1, -1, -1):
		if entries[i].key == name:
			if stub == null or entries[i].stub == stub:
				entries.remove_at(i)
			break

func try_get_asset(name: String) -> PackedScene:
	for info in entries:
		if info.key == name:
			return info.prefab
	return null

func try_get_random() -> PrefabReferenceInfo:
	var valid := get_valid_prefab_reference_infos()
	if valid.is_empty():
		return null
	return valid[randi() % valid.size()]

func get_random_prefab() -> PackedScene:
	var valid := get_valid_prefab_reference_infos()
	if valid.is_empty():
		return null
	return valid[randi() % valid.size()].prefab
