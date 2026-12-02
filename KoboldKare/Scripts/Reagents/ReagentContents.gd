extends RefCounted
class_name ReagentContents

# ReagentContents — ported from Unity ReagentContents.cs to Godot 4.
# Holds a set of reagent id -> volume, with mix / spill / metabolize and
# data-driven color / calorie / cleaning queries via ReagentDatabase.

signal changed

const METABOLIZE_EPSILON: float = 0.1  # C# metabolizationVolumeEpsilon

# reagent id (int) -> volume (float)
var _contents: Dictionary = {}
var _max_volume: float = INF  # C# float.MaxValue

func _init(max_volume: float = INF) -> void:
	_max_volume = max_volume

# ----- Volume -----
func get_volume() -> float:
	var total := 0.0
	for vol in _contents.values():
		total += vol
	return total

func get_total_volume() -> float:
	return get_volume()

func get_max_volume() -> float:
	return _max_volume

func set_max_volume(v: float) -> void:
	# C# SetMaxVolume: no-op on ~equal, spills overflow, fires changed.
	if absf(_max_volume - v) < 0.001:
		return
	_max_volume = v
	var vol := get_volume()
	if vol > _max_volume:
		spill(vol - _max_volume)
	_changed()

func is_full() -> bool:
	return get_volume() >= _max_volume - 0.001

func is_empty() -> bool:
	return get_volume() <= 0.001

# ----- Lookup -----
func get_volume_of(a) -> float:
	var id := _resolve_id(a)
	if id < 0:
		return 0.0
	return _contents.get(id, 0.0)

func get_volume_of_reagent(reagent) -> float:
	if reagent == null:
		return 0.0
	return _contents.get(ReagentDatabase.get_id(reagent), 0.0)

func has_reagent(a) -> bool:
	var id := _resolve_id(a)
	return id >= 0 and _contents.has(id) and _contents[id] > 0.0

func _resolve_id(a) -> int:
	if a == null:
		return -1
	if a is int:
		return a
	if a is Dictionary:
		return int(a.get("id", -1))
	if a is Object:
		if a.has_method("get_id"):
			return int(a.get_id())
		if "id" in a:
			return int(a.id)
	return -1

# ----- Mutators -----
# `world_container` mirrors C# AddMix(byte, float, GenericReagentContainer):
# when set, ReactionsDatabase.do_reactions fires for the introduced reagent.
# Internal mixes (consumption memory, spill bookkeeping) pass null.
func add_mix(a, b = null, world_container = null) -> void:
	if b == null:
		var id := _resolve_id(a)
		if id >= 0:
			var vol := 0.0
			if a is Dictionary:
				vol = float(a.get("volume", 0.0))
			elif "volume" in a:
				vol = float(a.volume)
			add_mix_id(id, vol, world_container)
	else:
		add_mix_id(int(a), float(b), world_container)

func add_mix_id(id: int, volume: float, world_container = null) -> void:
	# C#: contents[id].volume = Mathf.Max(0f, contents[id].volume + addVolume)
	if _contents.has(id):
		_contents[id] = maxf(0.0, float(_contents[id]) + volume)
	else:
		_contents[id] = volume
	if world_container != null:
		ReactionsDatabase.do_reactions(world_container, id)
	var total := get_volume()
	if total > _max_volume:
		spill(total - _max_volume)
	_changed()

func add_mix_from(other: ReagentContents, world_container = null) -> void:
	if other == null:
		return
	for id in other._contents:
		add_mix_id(int(id), float(other._contents[id]), world_container)

func add_substance(id: int, volume: float) -> void:
	add_mix_id(id, volume)

func override_reagent(id: int, volume: float) -> void:
	_contents[int(id)] = volume
	_changed()

func spill(amount: float) -> ReagentContents:
	var v := get_volume()
	var spill_contents := ReagentContents.new()
	if v <= 0.0:
		return spill_contents
	var spill_ratio := clampf(amount / v, 0.0, 1.0)
	for id in _contents.keys():
		var vol: float = _contents[id]
		spill_contents._contents[id] = vol * spill_ratio
		_contents[id] = vol * (1.0 - spill_ratio)
	_changed()
	return spill_contents

func clear() -> void:
	_contents.clear()
	_changed()

# Metabolize over delta_time using each reagent's half-life. Returns the
# portion that was metabolized (removed from this container).
func metabolize(delta_time: float) -> ReagentContents:
	var v := get_volume()
	var metabolized := ReagentContents.new()
	if v <= 0.0:
		return metabolized
	for id in _contents.keys():
		var reagent = ReagentDatabase.try_get_asset(id)
		var half_life := 0.0
		var hl = _reagent_field(reagent, "metabolization_half_life", "get_metabolization_half_life")
		if hl is float or hl is int:
			half_life = float(hl)
		var vol: float = _contents[id]
		var remaining: float
		if half_life <= 0.0:
			remaining = vol
		else:
			remaining = vol * pow(0.5, delta_time / half_life)
		# Kill tiny leftovers to avoid spamming infinitesimal updates.
		if vol <= METABOLIZE_EPSILON:
			metabolized._contents[id] = vol
			_contents[id] = 0.0
			continue
		var loss := maxf(vol - remaining, 0.0)
		_contents[id] = maxf(remaining, 0.0)
		metabolized._contents[id] = loss
	_changed()
	return metabolized

# ----- Data-driven queries -----
# Reagents may be Resources (Objects) or plain Dictionaries; this helper
# reads a value safely from either.
func _reagent_field(reagent, field: String, method: String):
	if reagent == null:
		return null
	if reagent is Dictionary:
		return reagent.get(field, null)
	if reagent is Object:
		if reagent.has_method(method):
			return reagent.call(method)
		if field in reagent:
			return reagent.get(field)
	return null

func is_cleaning_agent() -> bool:
	# C#: true when cleaners make up at least half the total volume.
	var total_cleaner_volume := 0.0
	for id in _contents:
		var reagent = ReagentDatabase.try_get_asset(id)
		var val = _reagent_field(reagent, "cleaning_agent", "is_cleaning_agent")
		if val is bool and val:
			total_cleaner_volume += float(_contents[id])
	return total_cleaner_volume >= get_volume() * 0.5

func get_calories() -> float:
	var total := 0.0
	for id in _contents:
		var vol: float = _contents[id]
		if vol <= 0.0:
			continue
		var reagent = ReagentDatabase.try_get_asset(id)
		var val = _reagent_field(reagent, "calories", "get_calories")
		if val is float or val is int:
			total += float(val) * vol
	return total

func get_value() -> float:
	var total := 0.0
	for id in _contents:
		var vol: float = _contents[id]
		if vol <= 0.0:
			continue
		var reagent = ReagentDatabase.try_get_asset(id)
		var val = _reagent_field(reagent, "value", "get_value")
		if val is float or val is int:
			total += float(val) * vol
	return total

func get_color() -> Color:
	# C#: empty container is Color.white; otherwise volume-weighted mix.
	var v := get_volume()
	if v <= 0.0:
		return Color.WHITE
	var total := Color.BLACK
	for id in _contents:
		var vol: float = _contents[id]
		if vol <= 0.0:
			continue
		var reagent = ReagentDatabase.try_get_asset(id)
		var c = _reagent_field(reagent, "color", "get_contributing_color")
		if c is Color:
			total += c * (vol / v)
	return total

# ----- Copy / iteration -----
func copy_from(other: ReagentContents) -> void:
	if other == null:
		return
	_contents = other._contents.duplicate()
	_max_volume = other._max_volume

func get_reagent_ids() -> Array:
	return _contents.keys()

# ----- Serialization (JSONNode == Dictionary in this port) -----
# Two call styles are supported:
#   save(node, key)   -> C# style, writes into node[key] (Kobold, stations).
#   save()            -> legacy, returns a self-contained dict (containers/RPC).
func save(node = null, key := "") -> Dictionary:
	if node == null:
		return {"maxVolume": _max_volume, "contents": _contents.duplicate()}
	var root := {}
	root["maxVolume"] = _max_volume
	var reagents: Array = []
	for id in _contents:
		var vol: float = _contents[id]
		if vol <= 0.0:
			continue
		var pair := {}
		var reagent = ReagentDatabase.try_get_asset(id)
		var name: String = ""
		if reagent is Object and reagent.has_method("get_key"):
			name = str(reagent.get_key())
		elif reagent is Dictionary and reagent.get("name"):
			name = str(reagent["name"])
		elif reagent is Object and "localized_name" in reagent:
			name = str(reagent.localized_name)
		elif reagent is Object and "name" in reagent:
			name = str(reagent.name)
		else:
			name = "Water"
		pair["name"] = name
		pair["volume"] = vol
		reagents.append(pair)
	root["reagents"] = reagents
	node[key] = root
	return root

func load(node = null, key := "") -> void:
	if node == null:
		return
	if key != "" and node.has(key):
		_load_root(node[key])
	else:
		_load_root(node)

func _load_root(root) -> void:
	if not (root is Dictionary):
		return
	clear()
	_max_volume = float(root.get("maxVolume", root.get("max_volume", 100.0)))
	if root.has("reagents") and root["reagents"] is Array:
		var reagents: Array = root["reagents"]
		for i in range(reagents.size()):
			var r: Dictionary = reagents[i]
			var name: String = str(r.get("name", ""))
			var vol: float = float(r.get("volume", 0.0))
			var reagent = ReagentDatabase.try_get_asset(name)
			if reagent != null:
				override_reagent(ReagentDatabase.get_id(reagent), vol)
	if root.has("contents") and root["contents"] is Dictionary and _contents.is_empty():
		# Legacy flat id->volume map.
		for id in root["contents"]:
			_contents[id] = float(root["contents"][id])

func _to_string() -> String:
	return "[ReagentContents %.2f/%.2f]" % [get_volume(), _max_volume]

func _changed() -> void:
	changed.emit()
