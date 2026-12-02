extends Resource
class_name DickData

@export var balls_scale_curve: Curve
@export var balls_rotate_curve: Curve
@export var balls_translate_curve: Curve
@export var bouncy_curve: Curve
@export var balls_translation_offset: float
@export var balls_volume_divisor: float
@export var zero_to_one_log_curve: Curve
@export var full_flaccid_curve: Curve
@export var full_flaccid_name: String
@export var partial_flaccid_curve: Curve
@export var partial_flaccid_name: String
@export var jiggle_elasticity_curve: Curve
@export var jiggle_friction_curve: Curve
@export var jiggle_gravity: Vector3
@export var arousal_curve: Curve
@export var arousal_bounce_curve: Curve
@export var bigger_balls_blendshape_name: String
@export var confine_blendshape_name: String
@export var squish_blendshape_name: String
@export var pull_blendshape_name: String
@export var cum_blendshape_name: String
@export var pumping_sounds: Array[AudioStream]
@export var plapping_sounds: Array[AudioStream]
@export var sliding_sound: AudioStream
@export var penetrator_layer_name: String
@export var output_stream_prefab: PackedScene
@export var strand_material: Material
@export var lod_screen_transition_height_curve: Curve
@export var dick_scale_volume_divisor: float
@export var dick_scale_curve: Curve
@export var dick_rotate_curve: Curve
@export var dick_translate_curve: Curve
@export var dildo_jiggle_friction_curve: Curve
@export var dildo_jiggle_elastic_curve: Curve

func _init() -> void:
	# Initialize any default values if needed
	pass
