extends SceneTree
## Headless gate: the staged island terrain must carry the empirically
## validated transform (X/Z from the bundle-authored corner position; Y from
## the Wave-5 heightbase that puts the lawn at rock/water level).

func _init() -> void:
	var path := "res://mods/2964696240/resources/scenes/1koboldisland1_v2.tscn"
	var ps = ResourceLoader.load(path, "PackedScene")
	if ps == null:
		print("ISLAND GATE FAIL: load"); quit(1); return
	var root: Node = ps.instantiate()
	var tg: Node = root.get_node_or_null("22Organized/22Terrain/TerrainGrass")
	if tg == null:
		print("ISLAND GATE FAIL: TerrainGrass node missing"); quit(1); return
	var t: Transform3D = (tg as Node3D).transform
	print("TerrainGrass transform origin: ", t.origin)
	var ok: bool = absf(t.origin.x - (-36.400005)) < 0.01 and absf(t.origin.y - (-5.695374)) < 0.01 and absf(t.origin.z - 49.6) < 0.01
	print("ISLAND GATE ", ("PASS" if ok else "FAIL"), ": grass base at lawn level (Y=-5.695)")
	root.free()
	quit(0)
