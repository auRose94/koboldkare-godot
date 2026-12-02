extends Node3D
class_name Pachinko

# Prize inner class
class Prize:
    var location: Node3D
    var prize_prefab: PackedScene
    var spawn_vfx: PackedScene
    var display_shader: Shader
    var display: Node3D = null
    var spawn_vfx_instance: Node3D = null

    func _init(loc: Node3D, prefab: PackedScene, vfx: PackedScene, shader: Shader):
        location = loc
        prize_prefab = prefab
        spawn_vfx = vfx
        display_shader = shader

    func spawn():
        if prize_prefab == null:
            return
        # Clear old display
        if display != null:
            display.queue_free()
        # Instantiate display (simplified: just the prefab itself)
        display = prize_prefab.instantiate()
        location.add_child(display)
        # Apply shader to all mesh instances (optional)
        if display_shader != null:
            for mesh in display.find_children("*", "MeshInstance3D", true):
                mesh.material_override = ShaderMaterial.new()
                mesh.material_override.shader = display_shader
        # Spawn VFX instance
        if spawn_vfx_instance == null and spawn_vfx != null:
            spawn_vfx_instance = spawn_vfx.instantiate()
            location.add_child(spawn_vfx_instance)

    func claim():
        if prize_prefab == null:
            return
        # Spawn the actual prize
        var award = prize_prefab.instantiate()
        location.add_child(award)
        # Apply upward force if it's a RigidBody3D
        if award is RigidBody3D:
            award.apply_central_impulse(Vector3.UP * 10.0)
        # Play VFX
        if spawn_vfx_instance != null and spawn_vfx_instance.has_method("restart"):
            spawn_vfx_instance.restart()
        # Respawn the display
        spawn()

# Exports
@export var floater: Node3D = null
@export var display_sprite: Texture2D = null
@export var play_cost: float = 50.0
@export var ball_prefab: PackedScene = null
@export var ball_spawn_point: Node3D = null
@export var constant_force: Vector3 = Vector3.ZERO
@export var won_prize_clip: AudioStream = null
@export var ball_reset_clip: AudioStream = null
@export var hit_pin_clip: AudioStream = null
@export var game_start_clip: AudioStream = null
@export var prize_locations: Array[Node3D] = []
@export var prize_prefabs: Array[PackedScene] = []
@export var prize_vfx: Array[PackedScene] = []
@export var prize_shaders: Array[Shader] = []

var active_ball: Node3D = null
var audio_player: AudioStreamPlayer3D = null
var prizes: Array[Prize] = []

func _ready():
    audio_player = $AudioStreamPlayer3D
    if floater != null:
        floater.set_bounds(AABB(global_position, Vector3.ONE))
        floater.set_text(str(play_cost))
    # Build prize list
    for i in range(min(prize_locations.size(), prize_prefabs.size())):
        var shader = prize_shaders[i] if i < prize_shaders.size() else null
        var vfx = prize_vfx[i] if i < prize_vfx.size() else null
        var prize = Prize.new(prize_locations[i], prize_prefabs[i], vfx, shader)
        prizes.append(prize)
        prize.spawn()

func get_sprite(_kobold: Node3D) -> Texture2D:
    return display_sprite

func local_use(kobold: Node3D) -> void:
    if kobold.has_method("charge_money"):
        kobold.charge_money(play_cost)
    use()

func can_use(kobold: Node3D) -> bool:
    var has_money = true
    if kobold != null and kobold.has_method("has_money"):
        has_money = kobold.has_money(play_cost)
    return has_money and active_ball == null

func use() -> void:
    start_game()

func start_game() -> void:
    if active_ball != null:
        return
    spawn_ball()
    if audio_player != null and game_start_clip != null:
        audio_player.stream = game_start_clip
        audio_player.play()

func reset_game() -> void:
    if active_ball != null:
        active_ball.queue_free()
        active_ball = null

func destroy_ball() -> void:
    if active_ball != null:
        active_ball.queue_free()
        active_ball = null

func spawn_ball() -> void:
    if ball_prefab == null or ball_spawn_point == null:
        return
    active_ball = ball_prefab.instantiate()
    ball_spawn_point.add_child(active_ball)
    active_ball.global_position = ball_spawn_point.global_position
    if active_ball is RigidBody3D:
        active_ball.linear_velocity = constant_force

func distribute_prize(list_idx: int) -> void:
    if list_idx >= prizes.size():
        return
    if audio_player != null and won_prize_clip != null:
        audio_player.stream = won_prize_clip
        audio_player.play()
    prizes[list_idx].claim()

func reached_bottom(zone_id: int) -> void:
    destroy_ball()
    distribute_prize(zone_id)

func ball_stuck() -> void:
    if audio_player != null and ball_reset_clip != null:
        audio_player.play()
    reset_game()

func hit_pin() -> void:
    if audio_player != null and hit_pin_clip != null:
        audio_player.play()

func _validate_property(property: Dictionary) -> void:
    # No validation needed for this port
    pass

func save() -> void:
    pass

func load() -> void:
    pass