class_name FootstepSoundManager
extends Node3D

# FootstepSoundManager.gd
# Adapted from Unity C# script for Godot 4.
# Handles footstep sounds triggered by animation events.

# Assumed external classes/resources:
# - AudioPack: has get_clip() -> AudioStream
# - PhysicsMaterialDatabase: static class with get_physics_audio_group(material) -> PhysicsAudioGroup
# - PhysicsAudioGroup: has get_impact_clip(type, intensity) -> AudioStream
# - GameManager: autoload with walkable_ground_mask, sound_effect_group, spawn_audio_clip_in_world(clip, pos, volume, group)
# - TerrainAudio: node with get_material_at_point(point) -> Material

# Node references
var animator: AnimationPlayer
var skeleton: Skeleton3D

# Audio pack
var footstep_pack: AudioPack

# Grounded state (set externally, e.g., by a movement script)
var grounded: bool = false

func _ready():
	# Get child nodes (adjust paths as needed)
	animator = get_node_or_null("AnimationPlayer")
	skeleton = get_node_or_null("Skeleton3D")
	if not animator:
		push_warning("FootstepSoundManager: AnimationPlayer not found")
	if not skeleton:
		push_warning("FootstepSoundManager: Skeleton3D not found")

func set_footstep_pack(pack: AudioPack):
	footstep_pack = pack

# Called from an animation event (e.g., via AnimationPlayer's method call track)
# evt is a Dictionary with keys:
# - "int_parameter": int (0 for left foot, 1 for right)
# - "state_name": String (e.g., "Base Layer.Movement")
# - "clip_weight": float (0-1)
func do_footstep(evt: Dictionary):
	if not footstep_pack:
		return

	# Check if the animation state matches the grounded state
	var grounded_animation = evt.get("state_name", "") == "Base Layer.Movement"
	if grounded_animation and not grounded:
		return
	if not grounded_animation and grounded:
		return

	# Check clip weight
	if evt.get("clip_weight", 0.0) < 0.5:
		return

	# Determine foot bone
	var foot_bone_name = "LeftFoot" if evt.get("int_parameter", 0) == 0 else "RightFoot"
	var foot_bone_idx = skeleton.find_bone(foot_bone_name)
	if foot_bone_idx == -1:
		return
	var foot_pos = skeleton.get_bone_global_pose(foot_bone_idx).origin

	# Raycast downward from foot position
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(foot_pos, foot_pos + Vector3.DOWN * 1.0)
	var gm = GameManager.get_instance()
	query.collision_mask = gm.walkable_ground_mask if gm else 1
	query.exclude = [self]  # Exclude self
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var result = space_state.intersect_ray(query)
	if result.is_empty():
		return

	var hit_collider = result.collider
	var hit_point = result.position

	# Determine material from hit collider
	var material = null
	var terrain_audio = hit_collider.get_node_or_null("TerrainAudio")
	if terrain_audio:
		material = terrain_audio.get_material_at_point(hit_point)
	else:
		material = hit_collider.get_physics_material() if hit_collider is PhysicsBody3D else null

	# Get audio clip
	var clip = footstep_pack.get_clip()
	var group = PhysicsMaterialDatabase.get_physics_audio_group(material)
	if group:
		clip = group.get_impact_clip_by_type(PhysicsAudioGroup.SurfaceImpactType.FOOTSTEP, 1.0)

	# Spawn audio in world
	GameManager.spawn_audio_clip(clip, foot_pos, 0.8)
