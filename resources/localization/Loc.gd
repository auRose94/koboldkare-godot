extends Node
## Localization lookup for the ported Kobold Kare.
##
## Loads the exported Unity Localization CSVs at startup (no editor import needed,
## so this works headless / in exported builds):
##   - StringDatabase.csv               UI text:   key -> {locale: value}
##   - InputTexturesTable_paths.csv     input icons: key -> {locale: res:// path}
##
## Usage:
##   Loc.text("PLAY")             -> localized UI string (falls back to en, then the key)
##   Loc.texture("<Keyboard>/a")  -> res:// texture path for the active locale
##   Loc.has("PLAY"), Loc.has_texture(key), Loc.locales(), Loc.keys(), Loc.texture_keys()
##
## The active locale follows TranslationServer.get_locale() (set it with
## TranslationServer.set_locale("es") or via Project Settings / a --locale arg).

const BASE_LOCALE := "en"
const DB_CSV := "res://resources/localization/StringDatabase.csv"
const TX_CSV := "res://resources/localization/InputTexturesTable_paths.csv"

var _strings: Dictionary = {}   # key -> {locale(lower): value}
var _textures: Dictionary = {}  # key -> {locale(lower): res:// path}
var _string_keys: Array[String] = []
var _texture_keys: Array[String] = []
var _locales: Array[String] = []

func _ready() -> void:
	_load(DB_CSV, _strings)
	_load(TX_CSV, _textures)
	# Dictionary.keys() returns an untyped Array; assign() keeps the typed arrays valid.
	_string_keys.assign(_strings.keys())
	_texture_keys.assign(_textures.keys())
	for k in _strings:
		for l in _strings[k]:
			if not _locales.has(l):
				_locales.append(l)
	for k in _textures:
		for l in _textures[k]:
			if not _locales.has(l):
				_locales.append(l)
	_locales.sort()
	print("Loc: loaded %d strings, %d texture keys, %d locales (%s)" % [
		_strings.size(), _textures.size(), _locales.size(), ", ".join(_locales)])

# -- public API --------------------------------------------------------------
func text(key: String) -> String:
	var v := _lookup(_strings, key)
	return key if v == "" else v

func has(key: String) -> bool:
	return _strings.has(key)

func texture(key: String) -> String:
	return _lookup(_textures, key)

func has_texture(key: String) -> bool:
	return _textures.has(key)

func locales() -> Array[String]:
	return _locales.duplicate()

func keys() -> Array[String]:
	return _string_keys.duplicate()

func texture_keys() -> Array[String]:
	return _texture_keys.duplicate()

# -- internals ---------------------------------------------------------------
func _active_locale() -> String:
	return TranslationServer.get_locale().to_lower()

func _lookup(table: Dictionary, key: String) -> String:
	if not table.has(key):
		return ""
	var row: Dictionary = table[key]
	var loc := _active_locale()
	if row.has(loc) and row[loc] != "":
		return row[loc]
	if row.has(BASE_LOCALE) and row[BASE_LOCALE] != "":
		return row[BASE_LOCALE]
	return ""

func _load(path: String, target: Dictionary) -> void:
	if not FileAccess.file_exists(path):
		push_warning("Loc: missing " + path)
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("Loc: cannot open " + path)
		return
	var header: PackedStringArray = []
	var first := true
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "":
			continue
		var fields := _parse_csv_line(line)
		if first:
			first = false
			header = fields.slice(1)  # drop the leading "key" column
			continue
		if fields.size() < 2:
			continue
		var row := {}
		for i in range(header.size()):
			row[header[i].to_lower()] = fields[i + 1] if i + 1 < fields.size() else ""
		target[fields[0]] = row
	f.close()

## RFC-4180-ish single-line CSV parse: handles quoted fields, escaped quotes (""),
## and commas inside quotes.
func _parse_csv_line(line: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var field := ""
	var in_quotes := false
	var i := 0
	while i < line.length():
		var c := line[i]
		if in_quotes:
			if c == '"':
				if i + 1 < line.length() and line[i + 1] == '"':
					field += '"'
					i += 1
				else:
					in_quotes = false
			else:
				field += c
		else:
			if c == '"':
				in_quotes = true
			elif c == ",":
				out.append(field)
				field = ""
			else:
				field += c
		i += 1
	out.append(field)
	return out
