extends Node3D
## AudioReverbConsumer
## Simplified port from Unity's AudioReverbConsumer to Godot 4.
## Works with AudioReverbArea nodes and an AudioEffectReverb on a bus.

class AudioReverbData:
    var priority: int = 0
    var shape: Node3D = null
    var fade_distance: float = 1.0
    var hf_reference: float = 5000.0
    var density: float = 1.0
    var diffusion: float = 1.0
    var reverb_delay: float = 0.0
    var reverb: float = 0.0
    var reflect_delay: float = 0.0
    var reflections: float = 0.0
    var decay_hf_ratio: float = 0.5
    var decay_time: float = 1.0
    var room_hf: float = 0.0
    var room: float = 0.0
    var room_lf: float = 0.0
    var lf_reference: float = 250.0

    func _init() -> void:
        pass

    func copy_from(other: AudioReverbData) -> void:
        hf_reference = other.hf_reference
        density = other.density
        diffusion = other.diffusion
        reverb_delay = other.reverb_delay
        reverb = other.reverb
        reflect_delay = other.reflect_delay
        reflections = other.reflections
        decay_hf_ratio = other.decay_hf_ratio
        decay_time = other.decay_time
        room_hf = other.room_hf
        room = other.room
        room_lf = other.room_lf
        lf_reference = other.lf_reference

    static func lerp(a: AudioReverbData, b: AudioReverbData, t: float) -> AudioReverbData:
        a.hf_reference = lerpf(a.hf_reference, b.hf_reference, t)
        a.density = lerpf(a.density, b.density, t)
        a.diffusion = lerpf(a.diffusion, b.diffusion, t)
        a.reverb_delay = lerpf(a.reverb_delay, b.reverb_delay, t)
        a.reverb = lerpf(a.reverb, b.reverb, t)
        a.reflect_delay = lerpf(a.reflect_delay, b.reflect_delay, t)
        a.reflections = lerpf(a.reflections, b.reflections, t)
        a.decay_hf_ratio = lerpf(a.decay_hf_ratio, b.decay_hf_ratio, t)
        a.decay_time = lerpf(a.decay_time, b.decay_time, t)
        a.room_hf = lerpf(a.room_hf, b.room_hf, t)
        a.room = lerpf(a.room, b.room, t)
        a.room_lf = lerpf(a.room_lf, b.room_lf, t)
        a.lf_reference = lerpf(a.lf_reference, b.lf_reference, t)
        return a


class AudioReverbArea:
    var data: AudioReverbData = AudioReverbData.new()


@export var reverb_layer: int = 1
@export var target_bus: String = "Master"
@export var max_reverb_zones: int = 4

var default_settings: AudioReverbData = AudioReverbData.new()
var data: AudioReverbData = AudioReverbData.new()
var nearby_audio_reverb: Array[AudioReverbData] = []
var colliders: Array[CollisionObject3D] = []
var attached_camera: Camera3D = null
var listener: AudioListener3D = null
var reverb_effect: AudioEffectReverb = null


func _ready() -> void:
    # Get the camera and listener from this node or its children
    attached_camera = get_node_or_null("Camera3D") as Camera3D
    if attached_camera == null:
        attached_camera = get_node_or_null("Camera3D") as Camera3D
    if attached_camera == null:
        push_warning("AudioReverbConsumer: No Camera3D found on this node or as 'Camera3D' child.")
    
    listener = get_node_or_null("AudioListener3D") as AudioListener3D
    if listener == null:
        listener = get_node_or_null("AudioListener3D") as AudioListener3D
    if listener == null:
        push_warning("AudioReverbConsumer: No AudioListener3D found on this node or as 'AudioListener3D' child.")
    
    # Initialize default settings from the reverb effect on the target bus
    var bus_idx: int = AudioServer.get_bus_index(target_bus)
    if bus_idx == -1:
        push_warning("AudioReverbConsumer: Bus '" + target_bus + "' not found.")
        return
    
    for i in range(AudioServer.get_bus_effect_count(bus_idx)):
        var effect = AudioServer.get_bus_effect(bus_idx, i)
        if effect is AudioEffectReverb:
            reverb_effect = effect
            break
    
    if reverb_effect == null:
        push_warning("AudioReverbConsumer: No AudioEffectReverb found on bus '" + target_bus + "'.")
        return
    
    # Copy current effect parameters as defaults
    default_settings.hf_reference = reverb_effect.hf_reference
    default_settings.density = reverb_effect.density
    default_settings.diffusion = reverb_effect.diffusion
    default_settings.reverb_delay = reverb_effect.reverb_delay
    default_settings.reverb = reverb_effect.reverb
    default_settings.reflect_delay = reverb_effect.reflect_delay
    default_settings.reflections = reverb_effect.reflections
    default_settings.decay_hf_ratio = reverb_effect.decay_hf_ratio
    default_settings.decay_time = reverb_effect.decay_time
    default_settings.room_hf = reverb_effect.room_hf
    default_settings.room = reverb_effect.room
    default_settings.room_lf = reverb_effect.room_lf
    default_settings.lf_reference = reverb_effect.lf_reference
    
    data.copy_from(default_settings)
    
    # Pre-allocate arrays
    nearby_audio_reverb.resize(max_reverb_zones)
    colliders.resize(max_reverb_zones)


func _process(_delta: float) -> void:
    if attached_camera == null or listener == null or reverb_effect == null:
        return
    if not attached_camera.is_current() or not listener.is_active():
        return
    
    # Reset data to defaults
    data.copy_from(default_settings)
    
    # Perform sphere overlap
    var space_state := get_world_3d().direct_space_state
    var sphere_shape := SphereShape3D.new()
    sphere_shape.radius = 10.0
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = sphere_shape
    query.transform = global_transform
    query.collision_mask = reverb_layer
    query.collide_with_areas = true
    query.collide_with_bodies = true
    
    var results := space_state.intersect_shape(query, max_reverb_zones)
    
    var hit_count: int = mini(results.size(), max_reverb_zones)
    for i in range(hit_count):
        var collider: CollisionObject3D = results[i]["collider"]
        colliders[i] = collider
        # Look for AudioReverbArea in the collider's parent chain
        var area_node: Node = collider
        while area_node != null:
            if area_node.has_script() and area_node.get_script().get_global_name() == "AudioReverbArea":
                var area_script = area_node.get_script().new()
                # Actually we need to access the property, but we can't instantiate like that.
                # We'll assume the script has a property 'data' of type AudioReverbData.
                if area_node.has_method("get_data"):
                    var area_data = area_node.call("get_data")
                    if area_data is AudioReverbData:
                        nearby_audio_reverb[i] = area_data
                        break
            area_node = area_node.get_parent()
    
    # Sort by priority
    var valid_count = 0
    for i in range(hit_count):
        if nearby_audio_reverb[i] != null:
            valid_count += 1
    if valid_count > 0:
        var valid_array = nearby_audio_reverb.slice(0, valid_count)
        valid_array.sort_custom(func(a, b): return a.priority < b.priority)
        for i in range(valid_count):
            nearby_audio_reverb[i] = valid_array[i]
    
    # Lerp through zones
    for i in range(valid_count):
        var zone_data = nearby_audio_reverb[i]
        if zone_data.shape == null:
            continue
        var closest_point = zone_data.shape.global_position  # Simplified: use area origin
        var dist = global_position.distance_to(closest_point)
        var t = clampf((zone_data.fade_distance - dist) / zone_data.fade_distance, 0.0, 1.0)
        AudioReverbData.lerp(data, zone_data, t)
    
    # Apply to reverb effect
    reverb_effect.hf_reference = data.hf_reference
    reverb_effect.density = data.density
    reverb_effect.diffusion = data.diffusion
    reverb_effect.reverb_delay = data.reverb_delay
    reverb_effect.reverb = data.reverb
    reverb_effect.reflect_delay = data.reflect_delay
    reverb_effect.reflections = data.reflections
    reverb_effect.decay_hf_ratio = data.decay_hf_ratio
    reverb_effect.decay_time = data.decay_time
    reverb_effect.room_hf = data.room_hf
    reverb_effect.room = data.room
    reverb_effect.room_lf = data.room_lf
    reverb_effect.lf_reference = data.lf_reference