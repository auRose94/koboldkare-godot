class_name PhysicsAudioGroup
extends Resource

enum SurfaceImpactType { HARD, SOFT, FOOTSTEP }

@export var min_scrape_speed: float = 0.06
@export var surface_type: int = 0

class ImpactGroup:
	var impact_type: SurfaceImpactType = SurfaceImpactType.HARD
	var is_sorted_by_impact_velocity: bool = false
	var min_impact_magnitude: float = 1.0
	var max_impact_magnitude: float = 10.0
	var impact_sounds: Array[AudioStream] = []
	var scrape_sound: AudioStream

@export var impact_groups: Array = []
@export var associated_materials: Array[PhysicsMaterial] = []

# Static database for physics material lookup
static var _material_lookup: Dictionary = {}

func _init() -> void:
	add_to_lookup()

static func add_to_lookup(group: PhysicsAudioGroup = null) -> void:
	for mat in group.associated_materials:
		_material_lookup[mat] = group

static func get_physics_audio_group(material: PhysicsMaterial) -> PhysicsAudioGroup:
	return _material_lookup.get(material, null)

func _get_impact_group(other_surface_impact_type: SurfaceImpactType) -> ImpactGroup:
	var target_group: ImpactGroup = impact_groups[0]
	for group in impact_groups:
		if group.impact_type == other_surface_impact_type:
			target_group = group
			break
	return target_group

func get_scrape_clip(other_collider: CollisionObject3D) -> AudioStream:
	var other_group: PhysicsAudioGroup = get_physics_audio_group(other_collider.physics_material_override)
	if other_group != null:
		return get_scrape_clip_by_type(other_group.surface_type)
	return get_scrape_clip_by_type(SurfaceImpactType.HARD)

func get_scrape_clip_by_type(other_surface_impact_type: SurfaceImpactType) -> AudioStream:
	return _get_impact_group(other_surface_impact_type).scrape_sound

func get_impact_volume(other_collider: CollisionObject3D, impact_magnitude: float) -> float:
	var other_group: PhysicsAudioGroup = get_physics_audio_group(other_collider.physics_material_override)
	if other_group != null:
		return get_impact_volume_by_type(other_group.surface_type, impact_magnitude)
	return get_impact_volume_by_type(SurfaceImpactType.HARD, impact_magnitude)

func get_impact_volume_by_type(other_surface_impact_type: SurfaceImpactType, impact_magnitude: float) -> float:
	var target_group: ImpactGroup = _get_impact_group(other_surface_impact_type)
	var t: float = (impact_magnitude - target_group.min_impact_magnitude) / target_group.max_impact_magnitude
	return clampf(_cubic_out(0.02 + t) * 2.0, 0.0, 1.0)

func get_impact_clip(other_collider, impact_magnitude: float) -> AudioStream:
	var other_group: PhysicsAudioGroup = get_physics_audio_group(other_collider.physics_material_override)
	if other_group != null:
		return get_impact_clip_by_type(other_group.surface_type, impact_magnitude)
	return get_impact_clip_by_type(SurfaceImpactType.HARD, impact_magnitude)

func get_impact_clip_by_type(other_surface_impact_type: SurfaceImpactType, impact_magnitude: float) -> AudioStream:
	var target_group: ImpactGroup = _get_impact_group(other_surface_impact_type)
	if not target_group.is_sorted_by_impact_velocity:
		return target_group.impact_sounds.pick_random()
	var select: float = clampf((impact_magnitude - target_group.min_impact_magnitude) / target_group.max_impact_magnitude, 0.0, 1.0)
	return target_group.impact_sounds[int(floor(select * (target_group.impact_sounds.size() - 1)))]

static func _cubic_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)