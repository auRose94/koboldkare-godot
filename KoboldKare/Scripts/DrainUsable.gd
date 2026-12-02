extends Node3D

# Export variables
@export var drain_sound: AudioStream
@export var drain_container: Node
@export var display_sprite: Texture2D
@export var constructed: bool = true

var draining: bool = false
var audio_source: AudioStreamPlayer3D

func _ready():
    # Setup audio source
    if audio_source == null:
        audio_source = AudioStreamPlayer3D.new()
        add_child(audio_source)
        audio_source.stream = drain_sound
        audio_source.play_on_awake = false
        audio_source.max_distance = 10.0
        audio_source.attenuation_model = 1
        pass  # loop is on AudioStream, not AudioStreamPlayer3D
        audio_source.playing = false

func get_sprite(k: Node) -> Texture2D:
    return display_sprite

func can_use(k: Node) -> bool:
    return constructed and drain_container.volume > 0.01

func use():
    start_drain()

func start_drain():
    draining = true
    audio_source.playing = true

func _process(delta):
    if draining:
        if drain_container.volume > 0.01:
            drain_container.spill(delta * 10.0)
        else:
            audio_source.playing = false
            draining = false
