extends GenericUsable

@export var eat_symbol: Texture2D
@export var container: GenericReagentContainer
@export var destroy_on_eat: bool = true
@export var eat_sound_pack: AudioStream

func get_sprite(kobold: Node) -> Texture2D:
	return eat_symbol

func can_use(kobold: Node) -> bool:
	return container.volume() > 0.01 and kobold.belly_container.volume() < kobold.belly_container.max_volume()

func local_use(kobold: Node) -> void:
	super.local_use(kobold)
	var spill_amount = min(10.0, kobold.belly_container.max_volume() - kobold.belly_container.volume())
	var spill = container.spill(spill_amount)
	# Single-player: directly add the spilled contents to the kobold's belly
	kobold.belly_container.add_mix(spill)

func use() -> void:
	if destroy_on_eat:
		queue_free()
	GameManager.instance.spawn_audio_clip_in_world(eat_sound_pack, global_position)
