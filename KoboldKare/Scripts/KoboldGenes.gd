extends RefCounted
class_name KoboldGenes

# KoboldGenes — ported from Unity KoboldGenes.cs to Godot 4.
# The gene data structure defining a kobold's physical attributes. Drives
# blend shapes, bone scaling, and reagent effects.

# ----- Core attributes (C# defaults) -----
var max_energy: float = 5.0
var base_size: float = 20.0
var fat_size: float = 0.0
var ball_size: float = 0.0
var dick_size: float = 0.0
var breast_size: float = 0.0
var belly_size: float = 20.0
var metabolize_capacity_size: float = 20.0
var dick_thickness: float = 0.0
var hue: int = 0
var clothing_hue: int = 0
var brightness: int = 128
var saturation: int = 128
var dick_equip: int = CommandDick.UNEQUIP_ID
var grab_count: int = 1
var species: int = 0

# ----- Static RNG (Box-Muller, matching C# RandomGaussian) -----
static var _rng := RandomNumberGenerator.new()

static func next_gaussian(mean: float, standard_deviation: float) -> float:
	return mean + _random_gaussian() * standard_deviation

static func next_gaussian_clamped(mean: float, standard_deviation: float, min_val: float, max_val: float):
	# No return-type annotation: GDScript doesn't treat `while true` as a
	# guaranteed-infinite loop for control-flow analysis, so a declared return
	# type would raise "Not all code paths return a value".
	assert(mean + standard_deviation * 3.0 > min_val and mean - standard_deviation * 3.0 < max_val,
		"KoboldGenes: gaussian range too narrow for clamped draw.")
	var x: float
	while true:
		x = next_gaussian(mean, standard_deviation)
		if x >= min_val and x <= max_val:
			return x

static func _random_gaussian() -> float:
	var u: float
	var v: float
	var s: float
	while true:
		u = 2.0 * _rng.randf() - 1.0
		v = 2.0 * _rng.randf() - 1.0
		s = u * u + v * v
		if s < 1.0 and s != 0.0:
			break
	var fac := sqrt(-2.0 * log(s) / s)
	return u * fac

# ----- With() — return a copy with selected overrides (Dictionary) -----
# C# uses optional named parameters; Godot equivalent takes an override dict.
func with(overrides: Dictionary = {}) -> KoboldGenes:
	var c := duplicate_genes()
	for key in overrides:
		if key in c:
			c.set(key, overrides[key])
	return c

# ----- Randomize -----
func randomize(kobold_name: String = "", mean_multiplier: float = 1.0, standard_deviation_multiplier: float = 1.0) -> KoboldGenes:
	# Slight bias toward kobolds with dicks (more variety).
	if randf() > 0.4:
		breast_size = next_gaussian_clamped(2.5 * mean_multiplier, 2.5 * standard_deviation_multiplier, 0.0, INF)
		dick_equip = _get_random_dick()
	else:
		breast_size = next_gaussian_clamped(15.0 * mean_multiplier, 5.5 * standard_deviation_multiplier, 0.0, INF)
		dick_equip = CommandDick.UNEQUIP_ID

	ball_size = next_gaussian_clamped(10.0 * mean_multiplier, 5.5 * standard_deviation_multiplier, 5.0, INF)
	dick_size = next_gaussian_clamped(10.0 * mean_multiplier, 5.5 * standard_deviation_multiplier, 5.0, INF)
	# Fat only goes one way, so only half the gaussian curve.
	fat_size = next_gaussian_clamped(0.0, 3.2 * standard_deviation_multiplier, 0.0, INF)
	dick_thickness = next_gaussian_clamped(0.5, 0.12 * standard_deviation_multiplier, 0.0, INF)
	base_size = next_gaussian_clamped(20.0 * mean_multiplier, 2.5 * standard_deviation_multiplier, 0.0, INF)
	hue = randi_range(0, 255)
	# Don't randomize clothing hue — results are often weird.
	clothing_hue = hue
	brightness = int(roundf(next_gaussian_clamped(128.0, 35.0 * standard_deviation_multiplier, 0.0, 255.0)))
	saturation = int(roundf(next_gaussian_clamped(128.0, 35.0 * standard_deviation_multiplier, 0.0, 255.0)))
	if kobold_name.is_empty():
		var db = GameManager.get_player_database()
		var info = db.try_get_random()
		if info != null:
			kobold_name = info.get_key()
	species = _get_player_index(kobold_name)
	return self

# ----- Database lookups -----
static func _get_random_dick() -> int:
	var db = GameManager.get_penis_database()
	var info = db.try_get_random()
	if info == null:
		push_error("KoboldGenes: failed to get a dick, penis database is probably empty.")
		return CommandDick.UNEQUIP_ID
	var infos: Array = db.get_valid_prefab_reference_infos()
	return infos.find(info) + 1  # dick ids start at 1

static func _get_dick_index(name: String) -> int:
	var db = GameManager.get_penis_database()
	var infos: Array = db.get_valid_prefab_reference_infos()
	for i in range(infos.size()):
		if name.to_lower().find(infos[i].get_key().to_lower()) >= 0:
			return i + 1
	return _get_random_dick()

static func _get_dick_name(id: int) -> String:
	var db = GameManager.get_penis_database()
	var infos: Array = db.get_valid_prefab_reference_infos()
	if id < 1 or id > infos.size():
		push_error("KoboldGenes: dick with id %d not found (only %d elements)." % [id, infos.size()])
		return "None"
	return infos[id - 1].get_key()

static func _get_player_index(name: String) -> int:
	var db = GameManager.get_player_database()
	var infos: Array = db.get_valid_prefab_reference_infos()
	for i in range(infos.size()):
		if name.to_lower().find(infos[i].get_key().to_lower()) >= 0:
			return i
	return 0

static func _get_player_name(id: int) -> String:
	var db = GameManager.get_player_database()
	var infos: Array = db.get_valid_prefab_reference_infos()
	if id < 0 or id >= infos.size():
		return "Kobold"
	return infos[id].get_key()

# ----- Mix two gene pools (breeding) -----
static func mix(a: KoboldGenes, b: KoboldGenes) -> KoboldGenes:
	if a == null and b == null:
		push_error("KoboldGenes: tried to mix two null gene pools.")
		return KoboldGenes.new().randomize("Kobold")
	if a == null:
		return b
	if b == null:
		return a

	var c: KoboldGenes
	if randf() > 0.5:
		c = a.duplicate_genes()
	else:
		c = b.duplicate_genes()

	# Hue is angle-based, so lerp around the circle.
	var hue_ang_a := a.hue / 255.0
	var hue_ang_b := b.hue / 255.0
	c.hue = int(roundf(_circular_lerp(hue_ang_a, hue_ang_b, 0.5) * 255.0))
	c.clothing_hue = c.hue
	c.brightness = int(roundf(lerpf(a.brightness / 255.0, b.brightness / 255.0, 0.5) * 255.0))
	c.saturation = int(roundf(lerpf(a.saturation / 255.0, b.saturation / 255.0, 0.5) * 255.0))
	c.belly_size = lerpf(a.belly_size, b.belly_size, 0.5)
	c.metabolize_capacity_size = lerpf(a.metabolize_capacity_size, b.metabolize_capacity_size, 0.5)
	c.dick_size = lerpf(a.dick_size, b.dick_size, 0.5)
	c.ball_size = lerpf(a.ball_size, b.ball_size, 0.5)
	c.fat_size = lerpf(a.fat_size, b.fat_size, 0.5)
	c.base_size = lerpf(a.base_size, b.base_size, 0.5)
	c.max_energy = lerpf(a.max_energy, b.max_energy, 0.5)
	c.dick_thickness = lerpf(a.dick_thickness, b.dick_thickness, 0.5)
	c.grab_count = maxi(int(roundf(lerpf(float(a.grab_count), float(b.grab_count), 0.5))), 1)
	# If species differ, 30% chance to mutate to a new species.
	if a.species != b.species and randf() > 0.7:
		var db = GameManager.get_player_database()
		var infos: Array = db.get_valid_prefab_reference_infos()
		if infos.size() > 0:
			var max_species := maxi(a.species, b.species)
			c.species = (max_species + 1) % infos.size()
	return c

# Lerp a hue angle [0,1) around the color wheel.
static func _circular_lerp(a: float, b: float, t: float) -> float:
	var diff := fmod(b - a + 0.5, 1.0) - 0.5
	return fmod(a + diff * t + 1.0, 1.0)

# ----- Serialization (JSONNode == Dictionary in this port) -----
# Two call styles are supported:
#   save()           -> returns the flat gene-field dict (Plant).
#   save(node, key)  -> writes the field dict into node[key] (Kobold).
func _field_dict() -> Dictionary:
	return {
		"maxEnergy": max_energy,
		"baseSize": base_size,
		"fatSize": fat_size,
		"ballSize": ball_size,
		"dickSize": dick_size,
		"breastSize": breast_size,
		"bellySize": belly_size,
		"metabolizeCapacitySize": metabolize_capacity_size,
		"hue": hue,
		"clothingHue": clothing_hue,  # FIXME default should be hue if missing
		"brightness": brightness,
		"saturation": saturation,
		"dickEquip": "None" if dick_equip == CommandDick.UNEQUIP_ID else _get_dick_name(dick_equip),
		"grabCount": grab_count,
		"dickThickness": dick_thickness,
		"species": _get_player_name(species),
	}

func save(node = null, key := "") -> Dictionary:
	var root := _field_dict()
	if node != null and key != "":
		node[key] = root
	return root

func load(node = null, key := "") -> void:
	if node == null:
		return
	var root: Dictionary = node[key] if (key != "" and node.has(key)) else node
	_apply_field_dict(root)

func _apply_field_dict(root) -> void:
	if not (root is Dictionary):
		return
	max_energy = float(root.get("maxEnergy", 5.0))
	base_size = float(root.get("baseSize", 20.0))
	fat_size = float(root.get("fatSize", 0.0))
	ball_size = float(root.get("ballSize", 0.0))
	dick_size = float(root.get("dickSize", 0.0))
	breast_size = float(root.get("breastSize", 0.0))
	belly_size = float(root.get("bellySize", 20.0))
	metabolize_capacity_size = float(root.get("metabolizeCapacitySize", 20.0))
	hue = int(root.get("hue", 0))
	if root.has("clothingHue"):
		clothing_hue = int(root["clothingHue"])
	else:
		clothing_hue = hue  # Fallback to hue
	brightness = int(root.get("brightness", 128))
	saturation = int(root.get("saturation", 128))
	var dick_equip_str: String = str(root.get("dickEquip", "None"))
	dick_equip = CommandDick.UNEQUIP_ID if dick_equip_str == "None" else _get_dick_index(dick_equip_str)
	grab_count = int(root.get("grabCount", 1))
	species = _get_player_index(str(root.get("species", "")))
	dick_thickness = float(root.get("dickThickness", 0.0))

# ----- Duplicate / stringify -----
func duplicate_genes() -> KoboldGenes:
	var copy := KoboldGenes.new()
	copy.max_energy = max_energy
	copy.base_size = base_size
	copy.fat_size = fat_size
	copy.ball_size = ball_size
	copy.dick_size = dick_size
	copy.breast_size = breast_size
	copy.belly_size = belly_size
	copy.metabolize_capacity_size = metabolize_capacity_size
	copy.dick_thickness = dick_thickness
	copy.hue = hue
	copy.clothing_hue = clothing_hue
	copy.brightness = brightness
	copy.saturation = saturation
	copy.dick_equip = dick_equip
	copy.grab_count = grab_count
	copy.species = species
	return copy

func save_dict() -> Dictionary:
	var node := {}
	save(node, "genes")
	return node["genes"]

func load_dict(data: Dictionary) -> void:
	# Call _apply_field_dict directly: an unqualified `load(...)` inside this
	# class resolves to the global load() builtin, not the class method.
	_apply_field_dict(data)

func _to_string() -> String:
	return ("Kobold Genes:\n"
		+ "   maxEnergy: %s\n   baseSize: %s\n   fatSize: %s\n   ballSize: %s\n"
		+ "   dickSize: %s\n   breastSize: %s\n   bellySize: %s\n"
		+ "   metabolizeCapacitySize: %s\n   hue: %d\n   clothingHue: %d\n"
		+ "   brightness: %d\n   saturation: %d\n   dickEquip: %d\n   grabCount: %d\n"
		+ "   dickThickness: %s\n   species: %d") % [
			max_energy, base_size, fat_size, ball_size, dick_size, breast_size,
			belly_size, metabolize_capacity_size, hue, clothing_hue, brightness,
			saturation, dick_equip, grab_count, dick_thickness, species,
		]
