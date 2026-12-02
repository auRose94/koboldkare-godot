class_name Kobold
extends Node3D

## Kobold — the core entity.  Faithful Godot 4 port of Unity Kobold.cs (699 lines).
##
## Holds KoboldGenes, drives body modification through the reagent metabolism
## chain (DayNightCycle -> OnMetabolizationEvent -> ProcessReagents), and exposes
## the API used by PlayerPossession, Grabber, stations, cheats and objectives:
##   genes, energy, stimulation/cum, grab/release, dick attach, save/load.
##
## Base class is Node3D because the reconstructed scenes attach this script to
## Node3D nodes (the rigid body / ragdoll parts are siblings or children).

# ── PenetrableSet inner class ────────────────────────────────────────────────
class PenetrableSet:
	var penetratable: Node
	var ragdoll_attach_body: RigidBody3D
	var is_female_exclusive_anatomy: bool = false
	var can_lay_egg: bool = true
	var is_self_penetrable_on_ragdoll: bool = false

# ── Signals (C# events) ──────────────────────────────────────────────────────
signal energy_changed(value: float, max_value: float)
signal genes_changed(genes: KoboldGenes)
signal carried_changed(carried: bool)
signal quaff()

# C# `public static event KoboldSpawnAction spawned;` — emulated as a static
# listener list (Godot has no static signals), matching the codebase pattern.
static var _spawned_listeners: Array[Callable] = []

static func add_spawned_listener(action: Callable) -> void:
	if action not in _spawned_listeners:
		_spawned_listeners.append(action)

static func remove_spawned_listener(action: Callable) -> void:
	_spawned_listeners.erase(action)

func _emit_spawned() -> void:
	for cb in _spawned_listeners.duplicate():
		cb.call(self)

# ── Variables ────────────────────────────────────────────────────────────────
var penetratables: Array[PenetrableSet] = []
@export var attach_points: Array = []          # [{attach_point:int, target_transform:Node3D}]
var body: RigidBody3D = null
var belly_container: GenericReagentContainer = null
var belly_inflater: Node = null
var fatness_inflater: Node = null
var size_inflater: Node = null
var boobs_inflater: Node = null
@export var heart_hit_mask: int = 1
@export var heart_prefab: PackedScene = null
var metabolized_contents: ReagentContents = null
var energy: float = 1.0
var active_dicks: Array = []
var gargle_pack                                # AudioPack / InflatableSoundPack.SoundPack (untyped: scene-provided)
var tummy_grumbles                             # AudioPack / InflatableSoundPack.SoundPack (untyped: scene-provided)
var gargle_source: AudioStreamPlayer3D = null
var tummy_grumble_source: AudioStreamPlayer3D = null
@export var kobold_body_renderers: Array[MeshInstance3D] = []
var hip: Node3D = null
var controller: Node = null
var stimulation: float = 0.0
var stimulation_max: float = 10.0
var stimulation_min: float = -20.0
var grabbed: bool = false
var arousal: float = 0.0
var last_pump_time: float = 0.0
var _last_delta: float = 1.0 / 60.0
var _initialized: bool = false
var _genes: KoboldGenes = null
var consumed_reagents: ReagentContents = null
var addback_reagents: ReagentContents = null
var dick_object: Node = null
var saved_joint_anchors: Array[Vector3] = []

# ═══════════════════════════════════════════════════════════════════════════
# Lifecycle
# ═══════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	_awake()
	_start()

func _awake() -> void:
	# C# Awake() — idempotent.
	if _initialized:
		return
	_initialized = true
	consumed_reagents = ReagentContents.new()
	addback_reagents = ReagentContents.new()
	if belly_container == null:
		belly_container = GenericReagentContainer.new()
		belly_container.name = "BellyContainer"
		add_child(belly_container)
	belly_container.container_type = GenericReagentContainer.ContainerType.MOUTH
	metabolized_contents = ReagentContents.new(20.0)
	_set_max_volume(20.0)
	_enable_inflaters()
	_ensure_audio_sources()
	_add_belly_sound_pack()

func _start() -> void:
	# C# Start()
	_find_components()
	last_pump_time = Time.get_ticks_msec() / 1000.0
	DayNightCycle.add_metabolization_listener(_on_metabolization_event)
	if belly_container != null and not belly_container.contents_changed.is_connected(_on_belly_contents_changed):
		belly_container.contents_changed.connect(_on_belly_contents_changed)
	PlayAreaEnforcer.add_tracked_object(self)
	if get_genes() == null:
		set_genes(KoboldGenes.new().randomize(name))
	_emit_spawned()

func _exit_tree() -> void:
	# C# OnDestroy()
	DayNightCycle.remove_metabolization_listener(_on_metabolization_event)
	if belly_container != null and belly_container.contents_changed.is_connected(_on_belly_contents_changed):
		belly_container.contents_changed.disconnect(_on_belly_contents_changed)
	PlayAreaEnforcer.remove_tracked_object(self)

func _find_components() -> void:
	if controller == null:
		controller = _find_descendant("KoboldCharacterController")
	if body == null:
		for rb in find_children("*", "RigidBody3D", true, false):
			body = rb
			break
	if hip == null:
		for child in get_children():
			if child is Node3D and child.name.to_lower().contains("hip"):
				hip = child
				break
	if hip == null:
		hip = self

func _find_descendant(what: String) -> Node:
	for child in find_children("*", what, true, false):
		return child
	return null

func _ensure_audio_sources() -> void:
	if tummy_grumble_source == null:
		tummy_grumble_source = AudioStreamPlayer3D.new()
		tummy_grumble_source.name = "TummyGrumbleSource"
		tummy_grumble_source.max_distance = 10.0
		add_child(tummy_grumble_source)
	if gargle_source == null:
		gargle_source = AudioStreamPlayer3D.new()
		gargle_source.name = "GargleSource"
		gargle_source.max_distance = 10.0
		add_child(gargle_source)

func _add_belly_sound_pack() -> void:
	# C# bellyInflater.AddListener(new InflatableSoundPack(...)) — guarded.
	if belly_inflater == null or not belly_inflater.has_method("add_listener"):
		return
	if tummy_grumbles == null or tummy_grumble_source == null:
		return
	if not (tummy_grumbles is InflatableSoundPack.SoundPack):
		return
	var pack := InflatableSoundPack.new(tummy_grumbles, tummy_grumble_source, self)
	belly_inflater.add_listener(pack)

func _enable_inflaters() -> void:
	for inflater in [belly_inflater, size_inflater, boobs_inflater, fatness_inflater]:
		if inflater != null and inflater.has_method("on_enable"):
			inflater.on_enable()

func _set_max_volume(value: float) -> void:
	if belly_container != null and belly_container.has_method("set_max_volume"):
		belly_container.set_max_volume(value)

# ═══════════════════════════════════════════════════════════════════════════
# Per-frame (C# Update — throbbing)
# ═══════════════════════════════════════════════════════════════════════════

func _process(delta: float) -> void:
	_last_delta = delta
	for dick in active_dicks:
		if dick == null:
			continue
		var boner_inflater = dick.get("boner_inflater") if dick is Object else null
		if boner_inflater == null or not boner_inflater.has_method("set_size"):
			continue
		var t := Time.get_ticks_msec() / 1000.0
		var size := arousal * 0.95 + (0.05 * clampf(sin(t * 2.0), 0.0, 1.0)) * arousal
		_safe_set_size(boner_inflater, size, dick.get("descriptor") if dick is Object else null)

func _physics_process(delta: float) -> void:
	# C# FixedUpdate()
	if grabbed:
		pump_up_dick(delta * 0.1)
	var ragdoller = get_ragdoller()
	if body != null and is_instance_valid(body) and not _is_ragdolled(ragdoller):
		body.angular_velocity = body.angular_velocity * 0.8
		var deflection_forgiveness_degrees: float = 5.0
		var cross = body.up.cross(Vector3.UP)
		var angle_deg = rad_to_deg(body.up.angle_to(Vector3.UP))
		var angle_diff = maxf(angle_deg - deflection_forgiveness_degrees, 0.0)
		body.apply_torque(cross * angle_diff)
	if (Time.get_ticks_msec() / 1000.0) - last_pump_time > 10.0:
		pump_up_dick(-delta * 0.01)

func _is_ragdolled(ragdoller) -> bool:
	if ragdoller == null:
		return false
	if ragdoller is Object:
		if "is_ragdolling" in ragdoller:
			return bool(ragdoller.is_ragdolling)
		if "ragdolled" in ragdoller:
			return bool(ragdoller.ragdolled)
	return false

func _safe_set_size(inflater, size: float, target = null) -> void:
	if inflater == null or not inflater.has_method("set_size"):
		return
	if target != null:
		inflater.set_size(size, target)
	else:
		inflater.set_size(size)

# ═══════════════════════════════════════════════════════════════════════════
# Gene API (C# GeneHolder)
# ═══════════════════════════════════════════════════════════════════════════

func get_genes() -> KoboldGenes:
	return _genes

func set_genes(new_genes: KoboldGenes) -> void:
	if new_genes == null:
		return
	# C# SetGenes override.
	# Removing the dick is 0 (CommandDick.UNEQUIP_ID).
	var old := _genes
	if new_genes.dick_equip == CommandDick.UNEQUIP_ID or old == null or new_genes.dick_equip != old.dick_equip:
		if dick_object != null:
			var dd := _find_descendant_in(dick_object, "DickDescriptor")
			if dd != null and dd.has_method("remove_from"):
				dd.remove_from(self)
			dick_object.queue_free()
			dick_object = null
	if (old == null or new_genes.dick_equip != old.dick_equip) and new_genes.dick_equip != CommandDick.UNEQUIP_ID:
		_attach_dick(new_genes.dick_equip)
	for dick_set in active_dicks:
		if dick_set == null:
			continue
		_apply_dick_set_size(dick_set, new_genes)
	var grabber := _find_descendant("Grabber")
	if grabber != null and grabber.has_method("set_max_grab_count"):
		grabber.set_max_grab_count(new_genes.grab_count)
	# Body size via the inflatables (guarded — Inflatable base is port-incomplete).
	var base_size := maxf(log(1.0 + new_genes.base_size / 20.0) / log(2.0), 0.2)
	if _is_ragdolled(get_ragdoller()):
		_safe_set_size_instant(size_inflater, base_size)
	else:
		_safe_set_size(size_inflater, base_size)
	_safe_set_size(fatness_inflater, log(1.0 + new_genes.fat_size / 20.0) / log(2.0))
	_safe_set_size(boobs_inflater, log(1.0 + new_genes.breast_size / 20.0) / log(2.0))
	if belly_container != null:
		_set_max_volume(new_genes.belly_size)
	if metabolized_contents != null:
		metabolized_contents.set_max_volume(new_genes.metabolize_capacity_size)
	_apply_body_color(new_genes)
	energy_changed.emit(energy, new_genes.max_energy)
	_genes = new_genes
	genes_changed.emit(_genes)

func _safe_set_size_instant(inflater, size: float) -> void:
	if inflater == null:
		return
	if inflater.has_method("set_size_instant"):
		inflater.set_size_instant(size)
	elif inflater.has_method("set_size"):
		inflater.set_size(size)

func _attach_dick(dick_id: int) -> void:
	var db = GameManager.get_penis_database()
	if db == null:
		return
	var infos: Array = db.get_valid_prefab_reference_infos()
	if infos.is_empty():
		push_warning("Kobold: penis database is empty, cannot attach dick %d." % dick_id)
		return
	var idx := clampi(dick_id - 1, 0, infos.size() - 1)
	var selected = infos[idx]
	if selected == null:
		return
	if idx != dick_id - 1:
		push_warning("Kobold: no dick with id %d, using %s." % [dick_id, selected.get_key()])
	var prefab = selected.get_prefab()
	var attach := get_attach_point_transform(WearableEquipment.AttachPoint.GENITALS)
	var inst: Node = null
	if prefab is PackedScene:
		inst = prefab.instantiate()
	if inst == null:
		return
	if attach is Node3D:
		attach.add_child(inst)
	else:
		add_child(inst)
	var dd := _find_descendant_in(inst, "DickDescriptor")
	if dd != null and dd.has_method("attach_to"):
		dd.attach_to(self)
	dick_object = inst

func _find_descendant_in(root: Node, what: String) -> Node:
	if root == null:
		return null
	for child in root.find_children("*", what, true, false):
		return child
	return null

func _apply_dick_set_size(dick_set, genes: KoboldGenes) -> void:
	if dick_set == null or not (dick_set is Object):
		return
	var size_inflater_ref = dick_set.get("dick_size_inflater")
	# C# SetGenes: every InflatableDick listener learns the new dick thickness
	# before the size pass.
	if size_inflater_ref != null and size_inflater_ref.has_method("get_inflatable_listeners"):
		for listener in size_inflater_ref.get_inflatable_listeners():
			if listener != null and listener.has_method("set_dick_thickness"):
				listener.set_dick_thickness(genes.dick_thickness)
	if size_inflater_ref != null and size_inflater_ref.has_method("set_size"):
		var descriptor = dick_set.get("descriptor")
		_safe_set_size(size_inflater_ref, 0.5 + log(1.0 + genes.dick_size / 20.0) / log(2.0), descriptor)
	var ball_inflater_ref = dick_set.get("ball_size_inflater")
	if ball_inflater_ref != null and ball_inflater_ref.has_method("set_size"):
		var descriptor = dick_set.get("descriptor")
		_safe_set_size(ball_inflater_ref, 0.5 + log(1.0 + genes.ball_size / 20.0) / log(2.0), descriptor)

func _apply_body_color(genes: KoboldGenes) -> void:
	# C# sets the _HueBrightnessContrastSaturation shader vector on each renderer.
	var hbcs := Vector4(genes.hue / 255.0, genes.brightness / 255.0, 0.5, genes.saturation / 255.0)
	var chbcs := Vector4(genes.clothing_hue / 255.0, genes.brightness / 255.0, 0.5, genes.saturation / 255.0)
	for r in kobold_body_renderers:
		if r == null or not is_instance_valid(r):
			continue
		var mat: Material = r.material
		if mat == null:
			continue
		if mat is ShaderMaterial:
			# Equipment vs body is decided by an EquipmentComponent in C#; approximate by
			# applying the body color (clothing color is a refinement).
			mat.set_shader_parameter("_HueBrightnessContrastSaturation", hbcs)

# ═══════════════════════════════════════════════════════════════════════════
# Body renderer management
# ═══════════════════════════════════════════════════════════════════════════

func add_kobold_body_renderer(renderer: MeshInstance3D) -> void:
	if renderer == null or renderer in kobold_body_renderers:
		return
	kobold_body_renderers.append(renderer)
	_prune_renderers()
	_register_renderer_with_inflatables(renderer, true)

func remove_kobold_body_renderer(renderer: MeshInstance3D) -> void:
	if renderer not in kobold_body_renderers:
		return
	kobold_body_renderers.erase(renderer)
	_prune_renderers()
	_register_renderer_with_inflatables(renderer, false)

func get_kobold_body_renderers() -> Array:
	return kobold_body_renderers

func _prune_renderers() -> void:
	for i in range(kobold_body_renderers.size() - 1, -1, -1):
		if kobold_body_renderers[i] == null or not is_instance_valid(kobold_body_renderers[i]):
			kobold_body_renderers.remove_at(i)

func _register_renderer_with_inflatables(renderer: MeshInstance3D, adding: bool) -> void:
	for listener in _get_inflatable_listeners():
		if listener == null:
			continue
		var method := "add_target_renderer" if adding else "remove_target_renderer"
		if listener.has_method(method):
			listener.call(method, renderer)

func _get_inflatable_listeners() -> Array:
	var out: Array = []
	for inflater in [belly_inflater, fatness_inflater, boobs_inflater]:
		if inflater != null and inflater.has_method("get_inflatable_listeners"):
			out.append_array(inflater.get_inflatable_listeners())
	return out

# ═══════════════════════════════════════════════════════════════════════════
# Energy
# ═══════════════════════════════════════════════════════════════════════════

func get_energy() -> float:
	return energy

func get_max_energy() -> float:
	if get_genes() == null:
		return 1.0
	return get_genes().max_energy

func set_energy(value: float) -> void:
	_set_energy(value)

@rpc("any_peer", "call_remote", "reliable")
func set_energy_rpc(new_energy: float) -> void:
	# C# SetEnergyRPC — invoked on the receiving peer.
	_set_energy(new_energy, true)

func _set_energy(new_energy: float, from_rpc: bool = false) -> void:
	# C# SetEnergyRPC body.  Fat is only drained by the owner (C# photonView.IsMine).
	var diff := new_energy - energy
	if diff < 0.0 and get_genes() != null and get_genes().fat_size > 0.0 and not from_rpc and is_multiplayer_authority():
		set_genes(get_genes().with({"fat_size": maxf(get_genes().fat_size + diff, 0.0)}))
	energy = maxf(0.0, new_energy)
	energy_changed.emit(energy, get_max_energy())

func try_consume_energy(amount: float) -> bool:
	# C# TryConsumeEnergy(byte amount)
	if energy < amount:
		return false
	var new_energy := maxf(0.0, energy - amount)
	_set_energy(new_energy)
	if multiplayer != null and multiplayer.has_peer():
		rpc("set_energy_rpc", new_energy)
	return true

# ═══════════════════════════════════════════════════════════════════════════
# Stimulation / cum / arousal
# ═══════════════════════════════════════════════════════════════════════════

func add_stimulation(s: float) -> void:
	stimulation += s
	if is_multiplayer_authority() and stimulation >= stimulation_max and try_consume_energy(1.0):
		cum()

@rpc("any_peer", "call_local", "reliable")
func cum() -> void:
	_cum()

func _cum() -> void:
	# C# Cum()
	if is_multiplayer_authority() and active_dicks.is_empty():
		var found_heart := _try_inject_love_into_nearby_heart()
		if not found_heart:
			_spawn_heart()
	for dick_set in active_dicks:
		if dick_set == null or not (dick_set is Object):
			continue
		var descriptor = dick_set.get("descriptor")
		if descriptor != null and descriptor.has_method("start_cum_routine"):
			descriptor.start_cum_routine(dick_set)
		elif descriptor != null and descriptor.has_method("cum_routine"):
			descriptor.cum_routine(dick_set)
	pump_up_dick(1.0)
	stimulation = stimulation_min

func _try_inject_love_into_nearby_heart() -> bool:
	# C# Cum() heart branch — guarded (PenetrationTech/BitBuffer are port-incomplete).
	if hip == null or heart_hit_mask == 0:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = 5.0
	query.transform = Transform3D(Basis.IDENTITY, hip.global_position)
	query.collide_with_bodies = true
	var results := space.intersect_shape(query, 8)
	for r in results:
		var collider = r.get("collider")
		if collider == null:
			continue
		var container = collider.get_parent() if collider.get_parent() != null else collider
		if str(container.name).find("Heart") < 0 and (heart_prefab == null or str(heart_prefab.resource_path).find("heart") < 0):
			continue
		var gc: Node = container
		# Inject 10 units of Love via the container's force_mix RPC when available.
		if gc != null and gc.has_method("force_mix_rpc"):
			var love = ReagentDatabase.try_get_asset("Love")
			if love != null:
				var contents := ReagentContents.new()
				contents.add_mix_id(ReagentDatabase.get_id(love), 10.0)
				gc.force_mix_rpc(contents.save(), get_instance_id(), GenericReagentContainer.InjectType.INJECT)
				return true
	return false

func _spawn_heart() -> void:
	# C# Cum() no-heart branch: instantiate heart prefab carrying our genes.
	if heart_prefab == null or hip == null:
		return
	var inst := heart_prefab.instantiate()
	inst.global_position = hip.global_position
	get_parent().add_child(inst)
	var holder: Node = inst
	if holder.has_method("set_genes") and get_genes() != null:
		holder.set_genes(get_genes())

func pump_up_dick(amount: float) -> void:
	if amount > 0.0:
		last_pump_time = Time.get_ticks_msec() / 1000.0
	arousal += amount
	arousal = clampf(arousal, 0.0, 1.0)

# ═══════════════════════════════════════════════════════════════════════════
# Dick / ragdoll accessors
# ═══════════════════════════════════════════════════════════════════════════

@rpc("any_peer", "call_local", "reliable")
func set_dick_rpc(dick_id: int) -> void:
	set_genes(get_genes().with({"dick_equip": dick_id}))

func get_ragdoller():
	return _find_descendant("Ragdoller")

func get_worth() -> float:
	# C# GetWorth()
	var genes := get_genes()
	if genes == null:
		return 5.0
	return 5.0 + (log(1.0 + (genes.base_size + genes.dick_size + genes.breast_size + genes.fat_size)) / log(2.0)) * 6.0

# ═══════════════════════════════════════════════════════════════════════════
# Grabbing (C# IGrabbable)
# ═══════════════════════════════════════════════════════════════════════════

func can_grab(_kobold: Kobold) -> bool:
	if controller == null:
		return true
	if "input_jump" in controller:
		return not bool(controller.input_jump)
	return true

@rpc("any_peer", "call_local", "reliable")
func on_grab_rpc(_kobold_id: int) -> void:
	_grabbed_changed(true)

func _grabbed_changed(new_value: bool) -> void:
	# C# OnGrabRPC / OnReleaseRPC shared bookkeeping.
	if new_value:
		grabbed = true
		carried_changed.emit(true)
		_set_controller_friction(0.1)
		_set_controller_enabled(false)
	else:
		carried_changed.emit(false)
		_set_controller_friction(1.0)
		grabbed = false
		_set_controller_enabled(true)
	if is_multiplayer_authority():
		var animator := _find_descendant("CharacterControllerAnimator")
		if animator != null and animator.has_method("stop_animation"):
			animator.stop_animation()

func _set_controller_friction(value: float) -> void:
	if controller != null and "friction_multiplier" in controller:
		controller.friction_multiplier = value

func _set_controller_enabled(enabled: bool) -> void:
	if controller != null and "set_physics_process" in controller:
		controller.set_physics_process(enabled)
	elif controller != null and "enabled" in controller:
		controller.enabled = enabled

@rpc("any_peer", "call_local", "reliable")
func on_release_rpc(_kobold_id: int, velocity: Vector3) -> void:
	_grabbed_changed(false)
	if not is_multiplayer_authority():
		return
	var ragdoller = get_ragdoller()
	if ragdoller != null and ragdoller.has_method("get_ragdoll_bodies"):
		for b in ragdoller.get_ragdoll_bodies():
			if b != null and b is RigidBody3D:
				b.linear_velocity = velocity
	if velocity.length() > 3.0:
		_throw_routine()
	# NOTE: the nearby-usable interaction is NOT proximity-driven — Unity fires
	# it from OnReleaseRPC (grab release). Calling it per-frame while walking
	# auto-used the nearest door every physics tick, which froze the player in
	# the door's sequence. Grabber.try_drop() drives it on release now.

func _throw_routine() -> void:
	# C# ThrowRoutine — guarded (Ragdoller.PushRagdoll/PopRagdoll are port-incomplete).
	var ragdoller = get_ragdoller()
	if ragdoller != null and ragdoller.has_method("push_ragdoll"):
		ragdoller.push_ragdoll()
	await get_tree().create_timer(3.0).timeout
	if ragdoller != null and ragdoller.has_method("pop_ragdoll"):
		ragdoller.pop_ragdoll()

func try_use_nearby_usable() -> void:
	# C# OnReleaseRPC — find nearest GenericUsable in radius and use it.
	# Public: Grabber.try_drop() invokes this on grab release (Unity contract).
	var radius := maxf(1.0, log(1.0 + scale.x) / log(2.0))
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = radius
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	var results := space.intersect_shape(query, 8)
	# Sort by distance to self.
	results.sort_custom(func(a, b): return a.get("position", global_position).distance_to(global_position) < b.get("position", global_position).distance_to(global_position))
	for r in results:
		var collider = r.get("collider")
		if collider == null:
			continue
		var node = collider
		while node != null:
			if node is GenericUsable:
				var usable = node as GenericUsable
				if usable.can_use(self):
					usable.local_use(self)
					return
			node = node.get_parent()

func physics_grabbable() -> bool:
	return true

func grab_transform() -> Node3D:
	return hip

func is_penetrating(_k: Kobold = null) -> bool:
	return false

func interact_to(_world_position: Vector3, _world_rotation: Quaternion) -> void:
	pump_up_dick(_last_delta * 0.02)

# ═══════════════════════════════════════════════════════════════════════════
# Reagents / metabolism
# ═══════════════════════════════════════════════════════════════════════════

func process_reagents(contents: ReagentContents) -> void:
	# C# ProcessReagents(ReagentContents contents) — drives the consumption
	# chain through one ReagentConsumptionContext (the port's `ref` bag; see
	# docs/CALLING_CONTRACT.md).
	if contents == null:
		return
	addback_reagents.clear()
	var genes := get_genes()
	if genes == null:
		return
	var ctx := ReagentConsumptionContext.new()
	ctx.kobold = self
	ctx.genes = genes
	ctx.energy = energy
	ctx.reagent_memory = consumed_reagents
	ctx.add_back = addback_reagents
	var passive_energy_generation := 0.025
	if ctx.energy < 1.0:
		if _is_ragdolled(get_ragdoller()):
			passive_energy_generation *= 4.0
		ctx.energy = move_toward(ctx.energy, 1.1, passive_energy_generation)
	for reagent_id in contents.get_reagent_ids():
		var reagent = ReagentDatabase.try_get_asset(reagent_id)
		if reagent == null:
			continue
		ctx.scriptable_reagent = reagent
		var pair_volume := contents.get_volume_of(reagent_id)
		ctx.amount_processed = pair_volume
		var event_obj = _get_consumption_event(reagent)
		if event_obj != null and event_obj.has_method("on_consume"):
			event_obj.on_consume(self, reagent, ctx)
		contents.override_reagent(reagent_id, maxf(pair_volume - ctx.amount_processed, 0.0))
	genes = ctx.genes
	var new_energy := ctx.energy
	if belly_container != null:
		belly_container.add_mix(contents, GenericReagentContainer.InjectType.INJECT)
		belly_container.add_mix(addback_reagents, GenericReagentContainer.InjectType.INJECT)
	var overflow_energy := maxf(new_energy - get_max_energy(), 0.0)
	if overflow_energy != 0.0:
		genes = genes.with({"fat_size": genes.fat_size + overflow_energy})
	set_genes(genes)
	if absf(energy - new_energy) > 0.001:
		energy = clampf(new_energy, 0.0, get_max_energy())
		energy_changed.emit(energy, get_max_energy())

func _get_consumption_event(reagent):
	# C# reagent.GetConsumptionEvent() — every reagent asset carries one; if a
	# gap in the data leaves it null, a plain base event still applies calories.
	if reagent == null:
		return ReagentConsumptionEvent.new()
	if reagent is Object and reagent.has_method("get_consumption_event"):
		var ev = reagent.get_consumption_event()
		if ev != null:
			return ev
	if reagent is Object and "reagent_consumption_event" in reagent and reagent.reagent_consumption_event != null:
		return reagent.reagent_consumption_event
	return ReagentConsumptionEvent.new()

func _on_metabolization_event(f: float) -> void:
	# C# OnMetabolizationEvent(float f)
	if not is_multiplayer_authority():
		return
	stimulation = move_toward(stimulation, 0.0, f * 0.08)
	if belly_container == null:
		return
	var vol := belly_container.metabolize(f)
	process_reagents(vol)

func _on_belly_contents_changed(contents: ReagentContents, inject_type: int) -> void:
	# C# OnBellyContentsChanged
	var size := log(1.0 + contents.get_volume() / 80.0) / log(2.0)
	_safe_set_size(belly_inflater, size)
	if inject_type != GenericReagentContainer.InjectType.SPRAY:
		return
	if belly_container == null:
		return
	if belly_container.volume() >= belly_container.max_volume() * 0.99:
		return
	quaff.emit()
	if gargle_source != null and (not gargle_source.playing):
		gargle_source.play()
		_wait_and_then_stop_gargling(0.25)

func _wait_and_then_stop_gargling(time: float) -> void:
	# C# WaitAndThenStopGargling(float time)
	await get_tree().create_timer(time).timeout
	if gargle_source != null:
		gargle_source.stop()

# ═══════════════════════════════════════════════════════════════════════════
# Animation delegation (CharacterControllerAnimator)
# ═══════════════════════════════════════════════════════════════════════════

func _find_animator() -> Node:
	return _find_descendant("CharacterControllerAnimator")

func begin_animation(first = null, ...rest) -> void:
	# Varargs delegator.  C# has no such method; callers in this port pass a
	# station index, a station, an (instance_id, index) pair, a (set, index)
	# pair, or nothing.  Normalize to the animator's begin_animation(set, station).
	var animator := _find_animator()
	if animator == null or not animator.has_method("begin_animation"):
		return
	var args: Array = []
	if first != null:
		args.append(first)
	args.append_array(rest)
	# Resolve the station set from this kobold's animator, if present.
	var set: IAnimationStationSet = null
	if animator.has_method("try_get_animation_station_set"):
		set = animator.try_get_animation_station_set()
	var stations: Array = []
	if set != null:
		stations = set.get_animation_stations()
	# Pick the station from the args.
	var station = null
	for a in args:
		if a is AnimationStation or (a is Node and "info" in a):
			station = a
			break
		if a is int and a < stations.size():
			station = stations[a]
			break
	if station == null and stations.size() > 0:
		station = stations[0]
	if set != null and station != null:
		animator.begin_animation(set, station)
	elif animator.has_method("stop_animation"):
		animator.stop_animation()

func stop_animation() -> void:
	var animator := _find_animator()
	if animator != null and animator.has_method("stop_animation"):
		animator.stop_animation()

func begin_animation_rpc(index: int) -> void:
	var animator := _find_animator()
	if animator == null or not animator.has_method("begin_animation_rpc"):
		return
	animator.begin_animation_rpc(get_instance_id(), index)

# ═══════════════════════════════════════════════════════════════════════════
# Attach points / milk
# ═══════════════════════════════════════════════════════════════════════════

func get_attach_point_transform(attach_point) -> Node3D:
	for point in attach_points:
		if point == null or not (point is Dictionary):
			continue
		if int(point.get("attach_point", -1)) == int(attach_point):
			return point.get("target_transform")
	return null

@rpc("any_peer", "call_local", "reliable")
func milk_routine() -> void:
	# C# MilkRoutine — milkLactator.StartMilking(this) (MilkLactator is port-incomplete).
	var lactator := _find_descendant("MilkLactator")
	if lactator != null and lactator.has_method("start_milking"):
		lactator.start_milking(self)

# ═══════════════════════════════════════════════════════════════════════════
# Save / Load (C# ISavable)
# ═══════════════════════════════════════════════════════════════════════════

func save(node) -> void:
	if node == null:
		return
	if get_genes() != null:
		get_genes().save(node, "genes")
	node["arousal"] = arousal
	if metabolized_contents != null:
		metabolized_contents.save(node, "metabolizedContents")
	if consumed_reagents != null:
		consumed_reagents.save(node, "consumedReagents")
	node["isPlayerControlled"] = _is_player_controlled()

func load(node) -> void:
	if node == null:
		return
	var loaded_genes := KoboldGenes.new()
	loaded_genes.load(node, "genes")
	arousal = float(node.get("arousal", 0.0))
	if metabolized_contents != null:
		metabolized_contents.load(node, "metabolizedContents")
	if consumed_reagents != null:
		consumed_reagents.load(node, "consumedReagents")
	var is_player := bool(node.get("isPlayerControlled", false))
	if is_player:
		_set_player_controlled()
	set_genes(loaded_genes)

func _is_player_controlled() -> bool:
	var pp = PlayerPossession.try_get_player_instance()
	return pp != null and pp.get_kobold() == self

func _set_player_controlled() -> void:
	var pp = PlayerPossession.try_get_player_instance()
	if pp != null and "cached_kobold" in pp:
		pp.cached_kobold = self
	var descriptor := _find_descendant("CharacterDescriptor")
	if descriptor != null and descriptor.has_method("set_player_controlled"):
		descriptor.set_player_controlled(CharacterDescriptor.ControlType.LOCAL_PLAYER)

# ═══════════════════════════════════════════════════════════════════════════
# Helpers
# ═══════════════════════════════════════════════════════════════════════════

func get_random_properties(total_budget: float, count: int) -> Array:
	# C# GetRandomProperties(float totalBudget, int count)
	var properties: Array = []
	var sum := 0.0
	for i in range(count):
		var v := randf() * total_budget
		properties.append(v)
		sum += v
	if sum <= 0.0:
		return properties
	var x := total_budget / sum
	for i in range(count):
		properties[i] = properties[i] * x
	return properties

func recursive_set_layer(t: Node, from_layer: int, to_layer: int) -> void:
	# C# RecursiveSetLayer — Godot has no per-node layers; kept as a no-op hook.
	for child in t.get_children():
		recursive_set_layer(child, from_layer, to_layer)

func _to_string() -> String:
	return "[Kobold %s energy=%.2f/%.2f]" % [name, energy, get_max_energy()]
