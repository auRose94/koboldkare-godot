extends RefCounted
class_name ReagentDatabase

## Ported from Unity ReagentDatabase.cs / Database<T>.cs.
##
## Assets are keyed by name (the Unity asset name, mirrored into
## ScriptableReagent.resource_name). GetID returns the asset's index in the
## alphabetically sorted key order — that index IS the reagent's byte id used
## everywhere (Reagent.id, ReagentContents maps, reactions, saves).
## get_id() == 0 means "not registered" (C# returns 0 for a missing key; id 0
## therefore belongs to whichever asset sorts first, same as the original).

const REAGENT_DATA_DIR := "res://resources/data/ScriptableReagent"
const REACTION_DATA_DIR := "res://resources/data/ScriptableReagentReaction"
const GUID_ASSET_MAP := "res://asset_catalog/guid_assets.json"

static var _sorted_names: Array = []      # alphabetically sorted asset names
static var _by_name: Dictionary = {}      # name -> ScriptableReagent (last wins)
static var _loaded: bool = false

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_reagents()
	_load_reactions()

static func _load_reagents() -> void:
	var dir := DirAccess.open(REAGENT_DATA_DIR)
	if dir == null:
		push_warning("ReagentDatabase: no reagent data at %s" % REAGENT_DATA_DIR)
		return
	# Pass 1: create every ScriptableReagent so GUID resolution can see them all.
	var blobs: Array = []
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var blob = load(REAGENT_DATA_DIR + "/" + file)
		if blob == null or not ("fields" in blob):
			continue
		var fields: Dictionary = blob.fields
		var reagent := ScriptableReagent.new()
		reagent.resource_name = str(fields.get("m_Name", file.get_basename()))
		if fields.has("color") and fields["color"] is Color:
			reagent.color = fields["color"]
		if fields.has("emission") and fields["emission"] is Color:
			reagent.emission = fields["emission"]
		reagent.value = float(fields.get("value", 1.0))
		reagent.metabolization_half_life = float(fields.get("metabolizationHalfLife", 0.0))
		reagent.cleaning_agent = bool(int(fields.get("cleaningAgent", 0)))
		reagent.calories = float(fields.get("calories", 0.0))
		add_asset(reagent)
		blobs.append(fields)
	# Pass 2: instantiate consumption events (may reference other reagents by GUID).
	var guid_map: Dictionary = _load_guid_map()
	for fields in blobs:
		var reagent: ScriptableReagent = _by_name[str(fields.get("m_Name", ""))]
		reagent.reagent_consumption_event = _instantiate_serialized_ref(fields, "consumptionEvent", guid_map)

static func _load_guid_map() -> Dictionary:
	var txt := FileAccess.get_file_as_string(GUID_ASSET_MAP)
	if txt.is_empty():
		return {}
	var parsed = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}

static func _load_reactions() -> void:
	var dir := DirAccess.open(REACTION_DATA_DIR)
	if dir == null:
		return
	var guid_map: Dictionary = _load_guid_map()
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var blob = load(REACTION_DATA_DIR + "/" + file)
		if blob == null or not ("fields" in blob):
			continue
		var fields: Dictionary = blob.fields
		var reaction := ScriptableReagentReaction.new()
		reaction.resource_name = str(fields.get("m_Name", file.get_basename()))
		reaction.reactants = _hydrate_reactants(fields.get("reactants", []), guid_map)
		reaction.products = _hydrate_reactants(fields.get("products", []), guid_map)
		ReactionsDatabase.add_asset(reaction)

static func _hydrate_reactants(list: Array, guid_map: Dictionary) -> Array:
	var out: Array = []
	for entry in list:
		if not (entry is Dictionary):
			continue
		var reactant := ScriptableReagentReaction.Reactant.new()
		var guid := str(entry.get("reactant", ""))
		var reagent: ScriptableReagent = null
		if guid_map.has(guid):
			var asset_info: Dictionary = guid_map[guid]
			reagent = _by_name.get(str(asset_info.get("class", "")), null)
		if reagent == null:
			continue  # reaction references a reagent we don't carry; skip whole entry
		reactant.reactant = reagent
		reactant.coefficient = float(entry.get("coefficient", 1.0))
		out.append(reactant)
	return out

## Instantiate a Unity SerializeReference field: fields[field_name] = {"rid": N},
## resolved against fields.references.RefIds[] = [{"rid": N, "type": {"class": X},
## "data": {...}}]. Falls back to a plain ReagentConsumptionEvent.
static func _instantiate_serialized_ref(fields: Dictionary, field_name: String, guid_map: Dictionary = {}) -> Resource:
	var ref = fields.get(field_name, null)
	if ref is Dictionary and ref.has("rid"):
		var rid = ref["rid"]
		var refs = fields.get("references", {}).get("RefIds", [])
		for entry in refs:
			if entry is Dictionary and entry.get("rid", null) == rid:
				var cls := str(entry.get("type", {}).get("class", ""))
				var data: Dictionary = entry.get("data", {})
				return _instantiate_class(cls, data, guid_map)
	return ReagentConsumptionEvent.new()

static var _class_script_cache: Dictionary = {}

static func _instantiate_class(cls: String, data: Dictionary, guid_map: Dictionary = {}) -> Resource:
	var script: Script = null
	if _class_script_cache.has(cls):
		script = _class_script_cache[cls]
	else:
		for gc in ProjectSettings.get_global_class_list():
			if str(gc.get("class", "")) == cls:
				script = load(str(gc.get("path", "")))
				break
		_class_script_cache[cls] = script
	var obj: Resource
	if script != null and script.can_instantiate():
		obj = script.new()
	else:
		push_warning("ReagentDatabase: no GDScript class %s, using base event" % cls)
		obj = ReagentConsumptionEvent.new()
	for key in data:
		var field := _snake_case(key)
		if not (field in obj):
			continue
		var value = data[key]
		# 32-hex GUID strings resolve to the asset they name (e.g. Cum's eggReagent).
		if value is String and value.is_valid_hex_number() and value.length() == 32 and guid_map.has(value):
			var asset_info: Dictionary = guid_map[value]
			if str(asset_info.get("path", "")).find("/ScriptableObjects/Reagents/") != -1:
				value = _by_name.get(str(asset_info.get("class", "")), null)
				if value == null:
					continue
		obj.set(field, value)
	return obj

static func _snake_case(s: String) -> String:
	var out := s[0].to_lower()
	for i in range(1, s.length()):
		var c := s[i]
		if c >= "A" and c <= "Z":
			out += "_" + c.to_lower()
		else:
			out += c
	return out

# ----- Database<T> surface -----

static func get_id(reagent) -> int:
	# C# Database<T>.GetID: alphabetical index of the asset's name key.
	var key := ""
	if reagent == null:
		return 0
	if reagent is Dictionary:
		key = str(reagent.get("name", ""))
	elif "resource_name" in reagent:
		key = reagent.resource_name
	elif "name" in reagent:
		key = str(reagent.name)
	_ensure_loaded()
	if not _by_name.has(key):
		return 0
	return _sorted_names.find(key)

static func try_get_asset(id_or_name) -> Resource:
	_ensure_loaded()
	if id_or_name is String:
		return _by_name.get(id_or_name, null)
	if id_or_name is float:
		id_or_name = int(id_or_name)
	if id_or_name is int:
		if id_or_name >= 0 and id_or_name < _sorted_names.size():
			return _by_name[_sorted_names[id_or_name]]
		return null
	return null

static func get_assets() -> Array:
	_ensure_loaded()
	var out: Array = []
	for name in _sorted_names:
		out.append(_by_name[name])
	return out

static func add_asset(asset: Resource, stub = null) -> void:
	_ensure_loaded()
	if asset == null:
		return
	var key: String = asset.resource_name
	if not _by_name.has(key):
		_sorted_names.append(key)
		_sorted_names.sort()
	_by_name[key] = asset

static func remove_asset(asset: Resource, stub = null) -> void:
	if asset == null:
		return
	var key: String = asset.resource_name
	if _by_name.has(key):
		_by_name.erase(key)
		_sorted_names.erase(key)
