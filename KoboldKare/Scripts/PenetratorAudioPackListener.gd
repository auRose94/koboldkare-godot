extends Node
## PenetratorAudioPackListener
## Ported from Unity C# script. Listens to penetration depth changes and triggers audio packs.

# Exported variables (similar to [SerializeField])
@export_range(0.0, 1.0) var local_distance_from_tip_of_dick: float = 0.0
@export var pack: AudioPack
@export var activate_on_enter: bool = false
@export var activate_on_exit: bool = false

# Internal references
var penetrator: Node
var old_depth: float = 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# If in editor, do not run game logic
	if Engine.is_editor_hint():
		return
	# Initialize old_depth (same as OnEnable)
	old_depth = 0.0

# Public method to initialize the listener with a penetrator (called externally)
func setup(p: Node) -> void:
	penetrator = p
	old_depth = 0.0

# Called when penetration depth changes
func _on_penetration_depth_change(new_depth: float) -> void:
	if Engine.is_editor_hint():
		return

	# Trigger audio on enter/exit based on thresholds
	if (new_depth > 0.0 and old_depth <= 0.0 and activate_on_enter) or \
		(new_depth <= 0.0 and old_depth > 0.0 and activate_on_exit):
		# Assuming GameManager is an autoload with SpawnAudioClipInWorld method
		GameManager.instance.spawn_audio_clip_in_world(pack, penetrator.global_position)

	old_depth = new_depth

# Called externally by the penetration system
func notify_penetration_update(a: Node, b: Node, dist_to_hole: float) -> void:
	var real_dist: float = (1.0 - local_distance_from_tip_of_dick) * a.get_world_length()
	var penetrate_dist: float = real_dist - dist_to_hole
	_on_penetration_depth_change(penetrate_dist)

func _draw() -> void:
	pass