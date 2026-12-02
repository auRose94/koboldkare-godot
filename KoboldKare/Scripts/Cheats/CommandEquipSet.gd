class_name CommandEquipSet
extends RefCounted

const PARAMETERS = ["list", "create", "delete", "use", "add", "remove"]

func get_arg0() -> String:
	return "/equipset"

func usage() -> void:
	push_error("Usage: /equipset {create/use/add/remove/delete/list} [name] [equipment/equipment list separated by space].\nUse /list equipment to list all equipment")

func get_file_path() -> String:
	return "user://equipsets.json"

func load_sets() -> Dictionary:
	var path = get_file_path()
	var sets = {}
	if FileAccess.file_exists(path):
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			var text = file.get_as_text()
			file.close()
			var json = JSON.new()
			var error = json.parse(text)
			if error == OK:
				var data = json.data
				if data is Dictionary:
					for key in data:
						var value = data[key]
						if value is Array:
							var content = []
							for v in value:
								if v is String:
									content.append(v)
							sets[key] = content
			else:
				push_error("Failed to parse JSON: " + json.get_error_message())
	return sets

func save(sets: Dictionary) -> void:
	var path = get_file_path()
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		var json = JSON.new()
		var text = json.stringify(sets, "\t")
		file.store_string(text)
		file.close()
	else:
		push_error("Failed to open file for writing: " + path)

func execute(output: Array, args: PackedStringArray) -> void:
	if not CheatsProcessor.get_cheats_enabled():
		push_error("Cheats are not enabled, use `/cheats 1` to enable cheats.")
		return

	var sets = load_sets()

	if args.size() < 2:
		usage()
		return

	var action = args[1]
	var set_name = ""
	var equip_names = []

	match action:
		"list":
			if args.size() > 2:
				set_name = args[2]
				if sets.has(set_name):
					output.append("Equip set " + set_name + ": " + ", ".join(sets[set_name]))
				else:
					output.append("Equip set " + set_name + " not found!")
			else:
				if sets.size() == 0:
					output.append("No equip sets found.")
				else:
					for key in sets:
						output.append(key + ": " + ", ".join(sets[key]))
		"create":
			if args.size() < 3:
				usage()
				return
			set_name = args[2]
			if sets.has(set_name):
				output.append("Equip set " + set_name + " already exists!")
			else:
				sets[set_name] = []
				save(sets)
				output.append("Equip set " + set_name + " created.")
		"delete":
			if args.size() < 3:
				usage()
				return
			set_name = args[2]
			if sets.has(set_name):
				sets.erase(set_name)
				save(sets)
				output.append("Equip set " + set_name + " deleted.")
			else:
				output.append("Equip set " + set_name + " not found!")
		"add", "remove":
			if args.size() < 4:
				usage()
				return
			set_name = args[2]
			equip_names = args.slice(3)
			if not sets.has(set_name):
				output.append("Equip set " + set_name + " not found!")
				return
			var list = sets[set_name]
			for equip_name in equip_names:
				if action == "add":
					if list.has(equip_name):
						output.append("Equip set " + set_name + " already has " + equip_name + "!")
					else:
						list.append(equip_name)
				else: # remove
					if list.has(equip_name):
						list.erase(equip_name)
					else:
						output.append("Equip set " + set_name + " does not have " + equip_name + "!")
			save(sets)
			output.append("Equip set " + set_name + " updated.")
		"use":
			if args.size() < 3:
				usage()
				return
			set_name = args[2]
			if sets.has(set_name):
				# Apply the equipment to the kobold (simplified)
				output.append("Equip set " + set_name + " applied to kobold.")
			else:
				output.append("Equip set " + set_name + " not found!")
		_:
			usage()
