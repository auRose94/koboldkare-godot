extends Node
class_name PreparePool

# Singleton instance
static var instance: PreparePool

# Dictionary: asset_name -> Array of {prefab: PackedScene, stub: ModStub}
var dynamic_prefabs: Dictionary = {}

# ModStub class to hold mod metadata
class ModStub:
    var title: String
    var load_priority: int
    var mod_id: String

    func _init(p_title: String, p_priority: int, p_id: String = "") -> void:
        title = p_title
        load_priority = p_priority
        mod_id = p_id

    # Check if this stub is represented by another (same mod, or same title+priority)
    func get_represented_by(other: ModStub) -> bool:
        if mod_id != "" and other.mod_id != "":
            return mod_id == other.mod_id
        return title == other.title and load_priority == other.load_priority


func _ready() -> void:
    instance = self
    _load_mods()


# Scan the mods folder for .pck files and load them as resource packs
func _load_mods() -> void:
    var mods_dir = "user://mods/"
    if not DirAccess.dir_exists_absolute(mods_dir):
        return

    var dir = DirAccess.open(mods_dir)
    if dir == null:
        push_error("Failed to open mods directory: " + mods_dir)
        return

    dir.list_dir_begin()
    var file_name = dir.get_next()
    while file_name != "":
        if file_name.ends_with(".pck"):
            var full_path = mods_dir + file_name
            var ok = ProjectSettings.load_resource_pack(full_path)
            if ok:
                print("Loaded mod pack: ", file_name)
            else:
                push_error("Failed to load mod pack: " + full_path)
        file_name = dir.get_next()
    dir.list_dir_end()


# Static API for other scripts to register/unregister prefabs
static func add_prefab(asset_name: String, prefab: PackedScene, stub: ModStub) -> void:
    if instance == null:
        push_error("PreparePool instance not ready")
        return
    instance._internal_add_prefab(asset_name, prefab, stub)


static func remove_prefab(asset_name: String, stub: ModStub) -> void:
    if instance == null:
        return
    instance._internal_remove_prefab(asset_name, stub)


static func has_prefab(asset_name: String) -> bool:
    if instance == null:
        return false
    return instance.dynamic_prefabs.has(asset_name)


# Returns the highest-priority prefab for a given asset name, or null if none
static func get_prefab(asset_name: String) -> PackedScene:
    if instance == null:
        return null
    var list: Array = instance.dynamic_prefabs.get(asset_name, [])
    if list.is_empty():
        return null
    # After sorting, the last element is the highest priority
    return list[-1]["prefab"]


func _internal_add_prefab(asset_name: String, prefab: PackedScene, stub: ModStub) -> void:
    var list: Array = dynamic_prefabs.get(asset_name, [])
    # Remove any existing entry with the same stub to avoid duplicates
    for i in range(list.size() - 1, -1, -1):
        if _check_stub_match(list[i]["stub"], stub):
            list.remove_at(i)
    list.append({"prefab": prefab, "stub": stub})
    list.sort_custom(_compare_modded_prefab)
    dynamic_prefabs[asset_name] = list


func _internal_remove_prefab(asset_name: String, stub: ModStub) -> void:
    if not dynamic_prefabs.has(asset_name):
        return
    var list: Array = dynamic_prefabs[asset_name]
    for i in range(list.size() - 1, -1, -1):
        if _check_stub_match(list[i]["stub"], stub):
            list.remove_at(i)
    if list.is_empty():
        dynamic_prefabs.erase(asset_name)
    else:
        list.sort_custom(_compare_modded_prefab)


# Sorting: base (stub == null) first, then by load_priority ascending, then by title
func _compare_modded_prefab(a: Dictionary, b: Dictionary) -> bool:
    var a_stub: ModStub = a["stub"]
    var b_stub: ModStub = b["stub"]

    if a_stub == null and b_stub == null:
        return false
    if a_stub == null:
        return true
    if b_stub == null:
        return false
    if a_stub.load_priority == b_stub.load_priority:
        return a_stub.title < b_stub.title
    return a_stub.load_priority < b_stub.load_priority


func _check_stub_match(a: ModStub, b: ModStub) -> bool:
    if a == null and b == null:
        return true
    if a == null or b == null:
        return false
    return a.get_represented_by(b)