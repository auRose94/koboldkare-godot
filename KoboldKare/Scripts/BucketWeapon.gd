extends Node3D
class_name BucketWeapon
## BucketWeapon - Ported from Unity C# to Godot 4 GDScript
## Simplified for single-player (no Photon networking)

signal food_created(bucket: Node3D, food: Resource)  # Emitted when a new food display is created

# Static listener list (C# `public static event FoodCreatedAction foodCreated;`)
static var _food_created_listeners: Array[Callable] = []

static func add_food_created_listener(action: Callable) -> void:
    if action not in _food_created_listeners:
        _food_created_listeners.append(action)

static func remove_food_created_listener(action: Callable) -> void:
    _food_created_listeners.erase(action)

# Exported references (set in editor)
@export var bucket_splash_projectile: PackedScene
@export var container: GenericReagentContainer
@export var bucket_animator: AnimationPlayer
@export var default_bucket_display: Node3D
@export var body: RigidBody3D
@export var audio_pack: AudioStream
@export var projectile_count: int = 1
@export var projectile_volume: float = 10.0
@export var projectile_speed: float = 10.0
@export var barrel: Node3D  # The barrel transform for spawning projectiles

# Internal variables
var current_display: Node3D = null
var audio_source: AudioStreamPlayer3D
var player_fired: Node3D = null  # Reference to the kobold that fired (simplified)
var wait_time: float = 5.0

func _ready():
    # Setup audio source if not already present
    if audio_source == null:
        audio_source = AudioStreamPlayer3D.new()
        add_child(audio_source)
        audio_source.max_distance = 20.0
        audio_source.unit_size = 1.0  # Equivalent to spatialBlend
        audio_source.attenuation_model = 1
        pass  # loop is on AudioStream, not AudioStreamPlayer3D
        audio_source.stream = audio_pack
    # Connect container change signal
    if container:
        container.changed.connect(_on_reagents_changed)
        # Initial update
        _on_reagents_changed(container.get_contents(), GenericReagentContainer.InjectType.INJECT)
    # Hide audio initially
    audio_source.stream_paused = true
    audio_source.volume_db = 0.0
    # Ensure default display is active
    if default_bucket_display:
        default_bucket_display.visible = true
func _exit_tree():
    if container:
        container.changed.disconnect(_on_reagents_changed)
func _on_reagents_changed(contents: ReagentContents, inject_type: int) -> void:
    # Find the best display based on reagent volume
    var best_display: PackedScene = null
    var best_volume: float = 0.0
    var best_id: int = -1
    for reagent_id in contents:
        var volume: float = contents[reagent_id]
        if volume < 5.0:
            continue
        var match: Resource = ReagentDatabase.try_get_asset(reagent_id)
        if match == null:
            continue
        var display_prefab: PackedScene = match.get_display_prefab()
        if display_prefab == null:
            continue
        if volume > best_volume:
            best_display = display_prefab
            best_volume = volume
            best_id = reagent_id
    # Handle display switching
    if (best_display == null and current_display != null) or \
    (current_display != null and best_display != null and not current_display.name.contains(best_display.resource_path)):
        current_display.queue_free()
        current_display = null
        if default_bucket_display:
            default_bucket_display.visible = true
    if best_display != null and current_display == null:
        # Emit food created signal
        var match_asset: Resource = ReagentDatabase.try_get_asset(best_id)
        if match_asset:
            food_created.emit(self, match_asset)
            for cb in _food_created_listeners.duplicate():
                cb.call(self, match_asset)
        # Instantiate the display as child
        current_display = best_display.instantiate()
        add_child(current_display)
        if default_bucket_display:
            default_bucket_display.visible = false
# Called from animation when fire is complete
func _on_fire_complete() -> void:
    # In single-player, we always own this weapon
    if container == null or container.volume() < 0.1:
        return
    for i in range(projectile_count):
        var velocity: Vector3 = barrel.global_transform.basis.z * projectile_speed
        if player_fired != null:
            velocity += player_fired.body.linear_velocity * 0.5
        # Add random spread (simplified)
        velocity += Vector3(randf_range(-1.0,1.0), randf_range(-1.0,1.0), randf_range(-1.0,1.0)) * i * 2.0
        # Spill reagents from container
        var spilled_contents: ReagentContents = container.spill(projectile_volume)
        # Instantiate projectile
        if bucket_splash_projectile:
            var projectile: Node3D = bucket_splash_projectile.instantiate()
            get_tree().current_scene.add_child(projectile)
            projectile.global_transform = barrel.global_transform
            # Set velocity and contents on projectile (assuming it has these methods)
            if projectile.has_method("launch"):
                projectile.launch(body, velocity, spilled_contents)
            else:
                push_warning("Projectile does not have a launch method")
    # Play audio
    if audio_source and audio_pack:
        audio_source.stream = audio_pack
        audio_source.stream_paused = false
        audio_source.play()
        _disable_audio_after_delay()
func _disable_audio_after_delay() -> void:
    await get_tree().create_timer(wait_time).timeout
    if audio_source:
        audio_source.stream_paused = true
func _on_validate() -> void:
    # Editor validation (no-op in Godot, but kept for parity)
    pass
