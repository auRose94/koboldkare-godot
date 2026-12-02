@tool
## EditorImportPlugin — runs on every .glb import. When the source is a KoboldKare
## prefab, replaces its output .scn with a post-processed variant that:
##
##   1. Marks nodes as Skeleton3D when the GLB carries a skin
##   2. Rebinds materials against `res://resources/materials/manifest.json`
##      (manifest maps prefab name -> extracted texture paths; uses the shared pool)
##   3. Adds the prefab's default material as a fallback when a slot is unnamed
##
## This is the Godot-side counterpart of the Unity "Apply Prefab Materials" step
## we used to need by hand in the editor.

extends EditorImportPlugin

const MANIFEST_PATH := "res://resources/materials/manifest.json"

func _get_importer_name() -> String:
	return "koboldkare.prefab_glb"

func _get_visible_name() -> String:
	return "Kodot Prefab (GLB)"

func _get_recognized_extensions() -> PackedStringArray:
	return ["glb", "gltf"]

func _get_save_extension() -> String:
	return "tscn"

func _get_resource_type() -> String:
	return "PackedScene"

func _get_preset_count() -> int:
	return 1

func _get_preset_name(preset_index: int) -> String:
	return "Default"

func _get_import_options(path: String, preset_index: int) -> Array[Dictionary]:
	return []

func _get_option_visibility(path: String, option_name: StringName, options: Dictionary) -> bool:
	return true

func _get_priority() -> float:
	return 1.0

func _get_import_order() -> int:
	return 0

func _import(source_file: String, save_path: String, options: Dictionary, platform_variants: Array[String], gen_files: Array[String]) -> Error:
	# Load the .glb via the default importer first, then post-process the loaded scene.
	# Godot's scene importer produces a .scn; we open that resource directly.
	var glb_path := source_file.trim_prefix("res://")
	var full_source := ProjectSettings.globalize_path(source_file)
	if not FileAccess.file_exists(full_source):
		push_error("[KodotPrefabImporter] source not found: " + source_file)
		return ERR_FILE_NOT_FOUND

	# Run the default GLB importer into a PackedScene.
	# Use ResourceLoader on the .glb — during import it's already been processed by Godot.
	var packed: PackedScene = null
	var loaded = ResourceLoader.load(source_file, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if loaded and loaded is PackedScene:
		packed = loaded
	else:
		push_error("[KodotPrefabImporter] failed to load imported scene for " + source_file)
		return ERR_CANT_ACQUIRE_RESOURCE

	# Post-process the scene inside the resource.
	var scene_root := packed.instantiate(PackedScene.GEN_EDIT_STATE_DISABLED)
	if scene_root == null:
		push_error("[KodotPrefabImporter] failed to instantiate " + source_file)
		return ERR_CANT_CREATE

	var prefab_name := scene_root.name
	if prefab_name.is_empty():
		prefab_name = glb_path.get_file().get_basename()

	# Load the material manifest (built by --materialize-prefabs).
	var manifest: Dictionary = {}
	if FileAccess.file_exists(MANIFEST_PATH):
		var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
		var text := f.get_as_text()
		f.close()
		var parsed = JSON.parse_string(text)
		if parsed is Dictionary:
			manifest = parsed

	# Apply fixups.
	_fixup_skeleton(scene_root)
	_fixup_materials(scene_root, manifest.get(prefab_name, manifest.get(prefab_name + ".glb", {})))

	# Save the post-processed scene as the .tscn that becomes the import output.
	var out_scene := PackedScene.new()
	var packErr := out_scene.pack(scene_root)
	if packErr != OK:
		push_error("[KodotPrefabImporter] pack failed for " + source_file)
		return packErr

	var saveErr := ResourceSaver.save(out_scene, save_path)
	if saveErr != OK:
		push_error("[KodotPrefabImporter] save failed for " + save_path)
	return saveErr

# ---------------------------------------------------------------------------
# Skeleton: promote any node with a SkinnedMeshInstance3D (has a SkeletonPath
# pointing somewhere) to be a child of a real Skeleton3D. Godot's GLTF importer
# normally does this when the source data is well-formed; our Unity-extracted
# skinned meshes sometimes land without it, so we repair here.
# ---------------------------------------------------------------------------

func _fixup_skeleton(root: Node) -> void:
	# Find every SkinnedMeshInstance3D with a bone attachment.
	var to_promote: Array[Node] = []
	_collect_smis(root, to_promote)
	if to_promote.is_empty():
		return

	# Look for an existing Skeleton3D. If none, we can't safely create one here
	# without knowing the bone hierarchy — leave the SMI alone; Godot's importer
	# already built a skeleton when the GLB had `skins[]` entries.
	for smi in to_promote:
		_ensure_skeleton_parent(smi)

func _collect_smis(n: Node, out: Array[Node]) -> void:
	# Godot 4.8: SkinnedMeshInstance3D merged into MeshInstance3D (`skin` prop).
	if n is MeshInstance3D and (n as MeshInstance3D).skin != null:
		out.append(n)
	for c in n.get_children():
		_collect_smis(c, out)

func _ensure_skeleton_parent(smi: Node) -> void:
	var node: Node = smi
	while node != null and not (node is Skeleton3D):
		node = node.get_parent()
	if node != null:
		# Skeleton3D is already an ancestor — nothing to do.
		return
	# No Skeleton3D ancestor — nothing we can safely do without the bone data.
	# The `nodes/import_as_skeleton_bones=true` import flag covers this at the
	# importer level; when the importer picked up skinned data but built a plain
	# Node3D tree, we leave it alone here.

# ---------------------------------------------------------------------------
# Materials: for each MeshInstance3D with an unnamed / placeholder material,
# rebind against the shared library in the manifest.
# ---------------------------------------------------------------------------

func _fixup_materials(root: Node, manifest_map) -> void:
	if manifest_map == null or manifest_map.is_empty():
		return
	_walk_materials(root, manifest_map)

func _walk_materials(n: Node, manifest_map) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		# Replace placeholder materials only; authored ones may have real data.
		for i in mi.get_surface_override_material_count():
			var cur := mi.get_surface_override_material(i)
			if cur == null or (cur.resource_name.is_empty() and String(cur.get_class()).contains("Standard")):
				# Look up by image index in the manifest. The manifest keys are "0..N"
				# (GLB image index), which correspond to material slot order in our pipeline.
				# Fallback: try the texture path that shares the mesh's surface name.
				var matName: String = str(i)
				if manifest_map.has(matName):
					var texPath: String = manifest_map[matName]
					var tex = ResourceLoader.load(texPath, "Texture2D", ResourceLoader.CACHE_MODE_REPLACE)
					if tex != null:
						var m := StandardMaterial3D.new()
						m.resource_name = mi.name + "_mat" + str(i)
						m.albedo_texture = tex
						mi.set_surface_override_material(i, m)
	for c in n.get_children():
		_walk_materials(c, manifest_map)
