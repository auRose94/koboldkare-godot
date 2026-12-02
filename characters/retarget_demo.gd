extends SceneTree
## Retargeting demo: plays the exported Kobold animations on the REAL AbsolB
## mod body (exported live from the running game) via skeleton retargeting.
##
## Run: godot --headless --path . --script characters/retarget_demo.gd
## Prints per-bone pose-shape match (Hips/Neck heights) proving the retarget.

const SOURCE_GLTF := "res://models/characters/Kobold/KoboldSource.gltf"
const TARGET_GLTF := "res://models/characters/AbsolB/AbsolB.gltf"
const CLIP := "res://animations/KoboldIdle.tres"
const PROFILE := "res://animations/SkeletonProfileKobold.tres"
const BINDER := "res://characters/retarget_binder.gd"
const RENAME_PRESET := "RENAME_SPACED"

func _init():
	var src = load(SOURCE_GLTF).instantiate()
	get_root().add_child(src)
	await process_frame
	var src_sk = src.find_child("Skeleton3D", true, false)
	var tgt = load(TARGET_GLTF).instantiate()
	get_root().add_child(tgt)
	await process_frame
	var tgt_sk = tgt.find_child("Skeleton3D", true, false)

	var ap = AnimationPlayer.new()
	ap.name = "AP"
	src_sk.get_parent().add_child(ap)
	ap.root_node = NodePath("..")
	var lib = AnimationLibrary.new()
	lib.add_animation("KoboldIdle", load(CLIP))
	ap.add_animation_library("", lib)

	var binder = load(BINDER).new()
	binder.name = "RetargetBinder"
	binder.source_skeleton = src_sk.get_path()
	binder.target_skeletons = [tgt_sk.get_path()]
	binder.profile = load(PROFILE)
	binder.rename_map = binder.get(RENAME_PRESET)
	src.get_parent().add_child(binder)
	binder._ready()
	for c in src_sk.get_children():
		if c.get_class() == "RetargetModifier3D":
			c.set_use_global_pose(true)
	for i in 6:
		await process_frame
	ap.play("KoboldIdle")
	for i in 10:
		await process_frame

	var pairs := [["Hips", "Hips"], ["Head", "Neck"], ["Foot.L", "Left Foot"]]
	for pair in pairs:
		var si = src_sk.find_bone(pair[0])
		var ti = tgt_sk.find_bone(pair[1])
		if si < 0 or ti < 0:
			continue
		var sp = src_sk.get_bone_global_pose(si).origin
		var tp = tgt_sk.get_bone_global_pose(ti).origin
		print("retarget %s: src y=%.3f  tgt y=%.3f  match=%s" % [
			pair[0], sp.y, tp.y, absf(sp.y - tp.y) < 0.1])
	quit(0)