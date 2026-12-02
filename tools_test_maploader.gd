extends SceneTree
## Headless gate: MapLoader registry integrity.
##
## Reads the LIVE registry (MapLoader.MAP_SCENES / MAP_ALIASES — single source of
## truth, not a copy) and asserts the loadable invariants:
##   * every registered map's scene path exists on disk (no dangling loads), and
##   * every alias points at a real canonical key (no broken indirection).
## It also classifies entries for the human audit report: which point at the
## current re-exported scenes ("current") vs still-legacy exports that need a
## fresh Unity re-export + in-game verify before repointing, and flags any scene
## file registered under more than one canonical key (duplicate target).

func _init() -> void:
	var ml = preload("res://KoboldKare/Scripts/MapLoader.gd").new() as Node
	if ml == null:
		print("MAPLOADER AUDIT FAIL: could not instantiate MapLoader"); quit(1); return

	var scenes: Dictionary = ml.MAP_SCENES
	var aliases: Dictionary = ml.MAP_ALIASES

	var missing := []          # registered path that does not exist on disk
	var dangling_alias := []   # alias -> key not present in MAP_SCENES
	var dup_targets := []      # one scene file registered under >1 canonical key
	var current := []          # rewired to the new Wave-6 re-exported scenes
	var legacy := []           # still a pre-Wave-6 export (needs re-export + verify)
	var seen_target := {}

	for key in scenes.keys():
		var rec: Dictionary = scenes[key]
		var path := str(rec.get("path", ""))
		var title := str(rec.get("title", key))
		if path.is_empty() or not ResourceLoader.exists(path):
			missing.append("%s -> %s" % [key, path])
			continue
		# duplicate-target detection (two distinct canonical keys -> same file)
		if seen_target.has(path):
			dup_targets.append("%s <- [%s, %s]" % [path, seen_target[path], key])
		else:
			seen_target[path] = str(key)
		# current vs legacy: the two Wave-6 rewired entries live outside scenes/
		if path.begins_with("res://resources/scenes/") or "2964696240" in path:
			current.append("%s (%s)" % [key, title])
		else:
			legacy.append("%s -> %s" % [key, path])

	for a in aliases.keys():
		if not scenes.has(aliases[a]):
			dangling_alias.append("%s -> %s" % [a, aliases[a]])

	print("MAPLOADER AUDIT: %d canonical keys, %d aliases" % [scenes.size(), aliases.size()])
	for m in missing: print("  MISSING PATH  : ", m)
	for d in dangling_alias: print("  DANGLING ALIAS: ", d)
	for d in dup_targets: print("  DUP TARGET   : ", d)
	print("  CURRENT (rewired): ", current)
	print("  LEGACY count     : ", legacy.size())
	for l in legacy: print("      - ", l)

	var ok := missing.is_empty() and dangling_alias.is_empty()
	print("MAPLOADER AUDIT ", ("PASS" if ok else "FAIL"), ": all registered maps resolve, no dangling aliases")
	quit(0 if ok else 1)
