extends SceneTree
## Headless gate: MapLoader geometry classification.
## Directly drives MapLoader._build_collision over a miniature map:
##   * SafeZone mesh  -> hidden, NO collision (trigger volume; was a trap)
##   * Foliage0_1     -> visible, NO collision (grass blades were walls)
##   * ColliderSimple -> hidden, collision built (physics-only mesh)
##   * Door_mesh      -> grabbable frozen RigidBody prop with CONVEX collision
##                       (concave rigidbodies fall through concave floors)
##   * plain mesh     -> visible + collision
##   * StarDoor node  -> floating requirement label attached
##   * fallback environment + sun added when the map has none

const MapLoaderScript := preload("res://KoboldKare/Scripts/MapLoader.gd")
const ContainerScript := preload("res://KoboldKare/Scripts/MonoBehaviourContainer.gd")


func _init() -> void:
	_run()


func _run() -> void:
	var ml = MapLoaderScript.new()
	var root := Node3D.new()
	get_root().add_child(root)
	# SceneTree _init runs before the tree is finalized: nodes added here are
	# not inside the tree yet (global_transform/_ready all fail). Wait one
	# frame so the world exists, then build the test map.
	await process_frame
	print("  [tree-probe] root in tree=", root.is_inside_tree())

	_mesh(root, "SafeZone_mesh")
	_mesh(root, "Foliage0_1")
	_mesh(root, "ColliderSimple_mesh")
	_mesh(root, "Door_mesh")
	_mesh(root, "Wall")
	# farm-plot rock: Plots/Row/SoilTile__N_/SoilTile/RockVariant
	var plots := Node3D.new()
	plots.name = "Plots"
	root.add_child(plots)
	var soil_wrapper := Node3D.new()
	soil_wrapper.name = "SoilTile__2_"
	plots.add_child(soil_wrapper)
	var soil := Node3D.new()
	soil.name = "SoilTile"
	soil_wrapper.add_child(soil)
	_mesh(soil, "RockVariant")
	var star_door := Node3D.new()
	star_door.name = "StarDoor"
	star_door.set_script(ContainerScript)
	star_door.set("unity_class", "StarDoor")
	star_door.set("fields", {"starRequirement": 2.0})
	root.add_child(star_door)

	ml._build_collision(root, "MainMap")
	await process_frame   # GrabbableProp attaches its hinge call_deferred

	var why: Array[String] = []

	var safe := root.get_node_or_null("SafeZone_mesh")
	if safe == null or safe.visible or safe.get_node_or_null("Collision") != null:
		why.append("SafeZone should be hidden with no collision")

	var foliage := root.get_node_or_null("Foliage0_1")
	if foliage == null or not foliage.visible or foliage.get_node_or_null("Collision") != null:
		why.append("Foliage should render without collision")

	var collider_mesh := root.get_node_or_null("ColliderSimple_mesh")
	if collider_mesh == null or collider_mesh.visible or collider_mesh.get_node_or_null("Collision") == null:
		why.append("Collider mesh should be hidden with collision")

	var body := root.get_node_or_null("Door_meshProp") as RigidBody3D
	if body == null:
		why.append("Door mesh should reparent under a RigidBody3D prop")
	else:
		if not body.freeze:
			why.append("door prop should spawn FROZEN (holds its frame until grabbed)")
		var shape_ok := false
		var grabbable_node: Node = null
		for child in body.get_children():
			if child is CollisionShape3D and child.shape is ConvexPolygonShape3D:
				shape_ok = true
			if child.get_script() != null and str(child.get_script().resource_path).ends_with("GrabbableProp.gd"):
				grabbable_node = child
		if not shape_ok:
			why.append("door prop needs CONVEX collision (concave falls through floors)")
		if grabbable_node == null:
			why.append("door prop needs a GrabbableProp marker")
		else:
			# grabbing wakes the frozen body (KK: grab the door, drag it aside)
			grabbable_node.on_grab_rpc(0)
			if body.freeze:
				why.append("grab should unfreeze the door prop")

	# --- plot rock: SoilTile/RockVariant -> frozen grabbable prop
	var rock_props := root.find_children("RockVariantProp", "RigidBody3D", true, false)
	var rock_prop := rock_props[0] if rock_props.size() > 0 else null
	if rock_prop == null:
		why.append("plot rock (SoilTile/RockVariant) should convert to a grabbable prop")
	elif not rock_prop.freeze:
		why.append("plot rock should spawn frozen")
	elif rock_prop.get_node_or_null("Grabbable") == null:
		why.append("plot rock missing its GrabbableProp marker")

	var wall := root.get_node_or_null("Wall")
	if wall == null or not wall.visible or wall.get_node_or_null("Collision") == null:
		why.append("plain meshes should render with collision")

	var label := star_door.get_node_or_null("StarRequirementLabel") as Label3D
	if label == null or label.text != "2 stars":
		why.append("StarDoor requirement label missing or wrong")

	if root.find_children("*", "WorldEnvironment", true, false).is_empty():
		why.append("fallback environment missing")
	if root.find_children("*", "DirectionalLight3D", true, false).is_empty():
		why.append("fallback sun missing")

	if why.is_empty():
		print("GEOM GATE PASS: zones, foliage, colliders, door props, labels, environment")
		quit(0)
	else:
		for w in why:
			print("  GEOM FAIL: ", w)
		quit(1)


func _mesh(parent: Node, name: String) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = name
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	mesh_instance.mesh = box
	parent.add_child(mesh_instance)
