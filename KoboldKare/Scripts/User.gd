extends Area3D
class_name User
## User script for Kobold Kare (Godot 4 port)
## Handles interaction with usable objects, camera positioning, and basic LAN multiplayer.
## Modding: loads .pck/.scn/.gd resources from a "mods" folder at startup.

# --- References ---
var internal_kobold: Node3D = null
var panel: Control = null
var use_image: TextureRect = null
var unknown_usable_sprite: Texture2D = null
var capsule_collider: CollisionShape3D = null

# --- Interaction state ---
var possible_usables: Array = []  # Each element: { "usable": GenericUsable, "node": Node3D }
var closest_usable: Node3D = null

# --- Networking (basic LAN via MultiplayerAPI) ---
# Host is authoritative. We check if this node is controlled by the local player.
# The Kobold parent node should have the multiplayer authority set.

func _ready():
    # Get references
    capsule_collider = $CollisionShape3D
    panel = get_node("../UI/UsePanel")  # Adjust path as needed
    use_image = get_node("../UI/UsePanel/UseImage")  # Adjust path
    unknown_usable_sprite = null

    # Load mods at startup
    _load_mods()

    # Connect area signals
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

    # Ensure we have a camera reference (could be cached)
    # We'll get it dynamically in _process

func _process(delta):
    # LateUpdate equivalent - only for local player
    if not _is_local_authority():
        return

    var owned_kobold = kobold
    if owned_kobold == null:
        return

    # Get camera
    var camera = get_viewport().get_camera_3d()
    if camera == null:
        return

    # Set rotation to camera's yaw (ignore pitch/roll)
    var camera_rot = camera.global_rotation
    global_rotation = Vector3(0, camera_rot.y, 0)

    # Compute desired position in front of camera
    var forward = -camera.global_transform.basis.z  # Godot forward is -Z
    var desired_position = camera.global_position + forward * (capsule_collider.shape.height * 0.5)

    # Move towards kobold but keep distance based on base size
    var kobold_pos = owned_kobold.global_position
    var distance = global_position.distance_to(kobold_pos)
    var base_size = owned_kobold.get_genes().base_size
    var max_distance = base_size * 0.2
    var target = desired_position.move_toward(kobold_pos, max(0.0, distance - max_distance))
    global_position = target

func _physics_process(delta):
    # FixedUpdate equivalent
    if not _is_local_authority():
        return

    if kobold != null:
        capsule_collider.shape.height = kobold.get_genes().base_size * 0.20
        # Update shape extents (capsule height changed)
        capsule_collider.shape.radius = capsule_collider.shape.height * 0.5  # approximate

    # Sort and update UI
    _sort_grabbables()
    possible_usables.clear()  # Will be repopulated by area signals

# --- Interaction handling ---
func _on_body_entered(body: Node3D):
    var usable = body.get_node_or_null("GenericUsable")  # Adjust as needed
    if usable != null:
        _add_usable(usable, body)

func _on_body_exited(body: Node3D):
    # Remove all entries with this body
    possible_usables = possible_usables.filter(func(entry): return entry["node"] != body)

func _add_usable(usable: Node3D, node: Node3D):
    # Avoid duplicates
    for entry in possible_usables:
        if entry["node"] == node:
            return
    possible_usables.append({"usable": usable, "node": node})

func _sort_grabbables():
    # Remove nulls and inactive
    possible_usables = possible_usables.filter(func(entry):
        return entry["node"] != null and entry["usable"] != null and entry["node"].is_inside_tree()
    )

    var closest: Node3D = null
    var closest_dist = INF

    for entry in possible_usables:
        var usable = entry["usable"]
        var node = entry["node"]
        if not usable.CanUse(kobold):
            continue
        if usable.global_position.distance_to(global_position) < closest_dist:
            closest = usable
            closest_dist = usable.global_position.distance_to(global_position)

    closest_usable = closest

    # Update UI
    if closest_usable != null:
        if panel and not panel.visible:
            panel.visible = true
        if use_image:
            var sprite = closest_usable.GetSprite(kobold)
            use_image.texture = sprite if sprite != null else unknown_usable_sprite
    else:
        if panel and panel.visible:
            panel.visible = false
        if use_image:
            use_image.texture = unknown_usable_sprite

func Use():
    if closest_usable != null:
        closest_usable.LocalUse(kobold)

# --- Helper: check if this node is controlled by local player ---
func _is_local_authority() -> bool:
    # In this simple LAN setup, host is server (ID 1) and clients have unique IDs.
    # The Kobold parent should have the multiplayer authority set.
    var parent = get_parent()
    if parent == null:
        return false
    return parent.is_multiplayer_authority()

# --- Mod loading (Godot way) ---
func _load_mods():
    # Scan mods folder (both project and user data)
    var mod_dirs = ["res://mods", "user://mods"]
    for dir_path in mod_dirs:
        if not DirAccess.dir_exists_absolute(dir_path):
            continue
        var dir = DirAccess.open(dir_path)
        if dir == null:
            continue
        dir.list_dir_begin()
        var file_name = dir.get_next()
        while file_name != "":
            if not dir.current_is_dir():
                var file_path = dir_path + "/" + file_name
                if file_name.ends_with(".pck"):
                    # Load PCK pack
                    var success = ProjectSettings.load_resource_pack(file_path)
                    if success:
                        print("Loaded mod pack: ", file_path)
                elif file_name.ends_with(".scn") or file_name.ends_with(".tscn"):
                    # Load scene resource (can be instantiated later)
                    var scene = load(file_path)
                    if scene:
                        print("Loaded mod scene: ", file_path)
                elif file_name.ends_with(".gd"):
                    # Load script (can be used for modded classes)
                    var script = load(file_path)
                    if script:
                        print("Loaded mod script: ", file_path)
            file_name = dir.get_next()
        dir.list_dir_end()

# --- Kobold property (cached) ---
func get_kobold() -> Node3D:
    if internal_kobold == null:
        internal_kobold = get_parent()  # Assuming User is direct child of Kobold
    return internal_kobold

var kobold:
    get:
        return get_kobold()