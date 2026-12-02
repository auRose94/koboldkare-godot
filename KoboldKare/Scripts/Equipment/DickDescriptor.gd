extends Node3D
class_name DickDescriptor

## DickDescriptor — faithful Godot 4 port of Unity DickDescriptor.cs (293 lines).
##
## DickInfo is mainly used to have an in-scene reference to a bunch of dick
## info. Most of the functionality of a dick is split between this descriptor
## and the external PenetrationTech addon (stubbed in this port — guarded
## with has_method()/has_signal() calls and # TODO(penetration) markers).
##
## Ported runtime API (C# -> snake_case):
##   Initialize()        -> initialize()
##   AttachTo(Kobold)    -> attach_to(k)
##   RemoveFrom(Kobold)  -> remove_from(k)
##   CumRoutine(DickSet) -> cum_routine(set)   (GDScript coroutine via await)
##   StartCoroutine(...) -> start_cum_routine(set)  (called by Kobold._cum)

signal cum_through(penetrable)

# Static listener list (C# `public static event CumThroughAction cumThrough;`) —
# Godot has no static signals; matches the Kobold/Dildo listener pattern.
static var _cum_through_listeners: Array[Callable] = []

static func add_cum_through_listener(action: Callable) -> void:
	if action not in _cum_through_listeners:
		_cum_through_listeners.append(action)

static func remove_cum_through_listener(action: Callable) -> void:
	_cum_through_listeners.erase(action)

# C# `Shader.PropertyToID("_HueBrightnessContrastSaturation")` (kept for parity;
# the actual tint pass lives in Kobold.SetGenes).
const BRIGHTNESS_CONTRAST_SATURATION = "_HueBrightnessContrastSaturation"

var attached_kobold: Node3D = null
var cumming: bool = false
# C# [HideInInspector] public int equipmentInstanceID — set by the equipment system.
var equipment_instance_id: int = 0
# Array of DickSet. Populated by the scene (or the port-glue discovery scan in
# _ready() when the array is still empty).
var dicks: Array = []

# ── DickSet (C# nested [System.Serializable] class) ──────────────────────────
class DickSet:
	var dick_container: Node3D = null
	var dick: Node3D = null                    # PenetrationTech.Penetrator (stub addon)
	var ball_size_inflater: Node = null        # Inflatable
	var dick_size_inflater: Node = null        # Inflatable
	var boner_inflater: Node = null            # Inflatable
	var attach_point: int = 0                  # WearableEquipment.AttachPoint value
	var cum_splat_projector_material: Material = null
	var attach_position: Vector3 = Vector3.ZERO
	var cum_sound_pack = null                  # AudioPack / AudioStream
	var descriptor: DickDescriptor = null
	var should_disable_vagina: bool = true
	# Port glue: the listener we registered (C# stores it in dick.listeners).
	var listener: PenetratorListener = null

	# C# `public bool inside { get; set; }` / `overpenetrated` — plain members here.
	var inside: bool = false
	var overpenetrated: bool = false

	func destroy() -> void:
		# C# GameObject.Destroy(dick.gameObject)
		if dick != null and is_instance_valid(dick):
			dick.queue_free()

# ── KoboldDickListener (C# nested PenetratorListener) ────────────────────────
class KoboldDickListener extends PenetratorListener:
	var attached_kobold: Node3D = null
	var dick_set = null    # DickDescriptor.DickSet (untyped to avoid a class cycle)
	var last_depth_dist: float = 0.0
	var penetrable_mem: Node = null

	func _init(kobold: Node3D, set = null) -> void:
		attached_kobold = kobold
		dick_set = set

	func on_penetration_start(penetrable: Node) -> void:
		penetrable_mem = penetrable

	func notify_penetration_update(_penetrator: Node, penetrable: Node, depth: float) -> void:
		# TODO(penetration): stub PenetratorListener plumbing — the C# driver
		# calls OnPenetrationDepthChange directly; adapt when the addon is real.
		if penetrable != null:
			penetrable_mem = penetrable
		on_penetration_depth_change(depth)

	func on_penetration_depth_change(depth_dist: float) -> void:
		var movement_amount := depth_dist - last_depth_dist
		if attached_kobold != null and is_instance_valid(attached_kobold):
			if attached_kobold.has_method("pump_up_dick"):
				attached_kobold.pump_up_dick(absf(movement_amount * 0.15))
			if attached_kobold.has_method("add_stimulation"):
				attached_kobold.add_stimulation(absf(movement_amount))
		last_depth_dist = depth_dist
		# TODO(penetration): the C# version consults a ClipListener on the hole
		# (allowForAllTheWayThrough) — not present in the stub addon yet.
		var arc_length := 0.0
		if penetrable_mem != null and penetrable_mem.has_method("get_spline"):
			var spline = penetrable_mem.get_spline()
			if spline != null and spline.has_method("get_total_length"):
				arc_length = spline.get_total_length()
		if dick_set != null:
			dick_set.inside = depth_dist != 0.0 and depth_dist < arc_length
			dick_set.overpenetrated = depth_dist >= arc_length

# ── Lifecycle ────────────────────────────────────────────────────────────────

func _ready() -> void:
	# Port glue: Unity fills `dicks` from serialized prefab data. Scenes built
	# procedurally in this port may not, so discover one DickSet per child
	# container that carries a Penetrator. Scene-provided data always wins.
	if dicks.is_empty():
		_discover_sets_from_children()

func initialize() -> void:
	# C# Initialize()
	for set in dicks:
		if set == null:
			continue
		set.descriptor = self
		for inflater in [set.boner_inflater, set.dick_size_inflater, set.ball_size_inflater]:
			if inflater != null and inflater.has_method("on_enable"):
				inflater.on_enable()

# ── Attach / detach (C# AttachTo / RemoveFrom) ───────────────────────────────

func attach_to(k: Node3D) -> void:
	initialize()
	# Kobolds are kinda loaded asynchronously, so awake most certainly needs to
	# be called (C# comment). Godot _ready() has already run by instantiate()
	# time, so nothing extra is required here.
	attached_kobold = k
	var attached_animator = _get_display_animator(k)
	var animator_was_enabled := _get_animator_active(attached_animator)
	_set_animator_active(attached_animator, true)
	for set in dicks:
		if set == null or set.dick_container == null or not is_instance_valid(set.dick_container):
			continue
		var scale: Vector3 = set.dick_container.scale
		set.descriptor = self
		# C#: set.dickContainer.parent = k.GetAttachPointTransform(set.attachPoint)
		var attach_target: Node3D = null
		if k.has_method("get_attach_point_transform"):
			attach_target = k.get_attach_point_transform(set.attach_point)
		if attach_target == null or not is_instance_valid(attach_target):
			# Port glue: C# would null-ref; fall back to the kobold hip so the
			# dick still attaches when the scene has no matching attach point.
			if "hip" in k and k.hip != null and is_instance_valid(k.hip):
				attach_target = k.hip
			else:
				attach_target = k
		set.dick_container.reparent(attach_target)
		set.dick_container.scale = scale
		set.dick_container.position = -set.attach_position
		set.dick_container.rotation = Vector3.ZERO  # Quaternion.identity
		var penetratables: Array = k.get("penetratables") if "penetratables" in k else []
		for penset in penetratables:
			if penset == null:
				continue
			_add_ignore_penetrable(set, penset.penetratable)
		if set.should_disable_vagina:
			for hole in penetratables:
				if hole != null and hole.is_female_exclusive_anatomy:
					_set_game_object_active(hole.penetratable, false)
		_register_listener(set, k)
		k.active_dicks.append(set)
	for set in dicks:
		if set == null or set.dick == null or not is_instance_valid(set.dick):
			continue
		# C#: enable every JiggleRigBuilder under the dick.
		for rig in set.dick.find_children("*", "JiggleRigBuilder", true, false):
			_set_game_object_active(rig, true)
	_set_animator_active(attached_animator, animator_was_enabled)

func remove_from(k: Node3D) -> void:
	# C# RemoveFrom(Kobold k)
	# Must've been removed already
	for set in dicks:
		if set == null:
			continue
		if not k.active_dicks.has(set):
			return
	var should_reenable_vagina := false
	var penetratables: Array = k.get("penetratables") if "penetratables" in k else []
	for set in dicks:
		if set == null:
			continue
		k.active_dicks.erase(set)
		for penset in penetratables:
			if penset == null:
				continue
			_remove_ignore_penetrable(set, penset.penetratable)
		_unregister_listener(set)
		should_reenable_vagina = should_reenable_vagina or set.should_disable_vagina
	if should_reenable_vagina:
		for hole in penetratables:
			if hole != null and hole.is_female_exclusive_anatomy:
				_set_game_object_active(hole.penetratable, true)
	if k == attached_kobold:
		attached_kobold = null

# ── Cum routine (C# CumRoutine) ──────────────────────────────────────────────

func start_cum_routine(set) -> void:
	# C# Kobold.Cum(): dickSet.descriptor.StartCoroutine(dickSet.descriptor.CumRoutine(dickSet)).
	# GDScript: calling an async func without awaiting starts it as a detached
	# coroutine — exactly StartCoroutine's semantics.
	cum_routine(set)

func cum_routine(set) -> void:
	# C# IEnumerator CumRoutine(DickSet set) — coroutine (uses await internally).
	if set == null:
		return
	var tree := get_tree()
	if tree == null:
		return
	if cumming:
		# C# `yield return new WaitUntil(() => !cumming)`
		while cumming:
			await tree.process_frame
	cumming = true
	var ball_size := 0.0
	if attached_kobold != null and is_instance_valid(attached_kobold) \
			and attached_kobold.has_method("get_genes"):
		var genes = attached_kobold.get_genes()
		if genes != null and "ball_size" in genes:
			ball_size = genes.ball_size
	# (1-1/(x/maxInput+1)) * maxPossibleResult
	var pulses_sample: float = (1.0 - 1.0 / (ball_size / 100.0 + 1.0)) * 60.0 + 5.0
	var pulses: int = ceili(pulses_sample)
	var pulse_duration := 0.8
	var targets := _collect_cum_blendshape_targets(set)
	for _i in range(pulses):
		if set.cum_sound_pack != null:
			GameManager.spawn_audio_clip_in_world(set.cum_sound_pack, _dick_tip_position(set))
		var pulse_start := _time_now()
		while _time_now() < pulse_start + pulse_duration:
			var t := (_time_now() - pulse_start) / pulse_duration
			_apply_cum_blendshapes(targets, t)
			await tree.process_frame
		_apply_cum_blendshapes(targets, -1.0)  # reset every cum blendshape to 0
		# C#: `!TryGetPenetrable(out hole) || !set.inside || no container in parent`
		var hole := _try_get_penetrable(set.dick)
		var hole_container = _find_reagent_container_ancestor(hole)
		if hole == null or not set.inside or hole_container == null:
			if set.overpenetrated:
				# C# cumThrough?.Invoke(pennedHole)
				emit_cum_through(hole)
			_spawn_cum_mozzarella(set, ball_size / float(pulses))
			continue
		_paint_hole_decal(set, hole)
		if attached_kobold != null and is_instance_valid(attached_kobold) \
				and attached_kobold.has_method("is_multiplayer_authority") \
				and attached_kobold.is_multiplayer_authority():
			var alloc := ReagentContents.new()
			var cum_reagent = ReagentDatabase.try_get_asset("Cum")
			if cum_reagent != null and cum_reagent.has_method("get_reagent"):
				alloc.add_mix(cum_reagent.get_reagent(ball_size / float(pulses)))
			_send_container_mix(hole_container, alloc)
	cumming = false

# ── Static event emit + legacy helpers (kept from the previous revision) ─────

func emit_cum_through(penetrable) -> void:
	cum_through.emit(penetrable)
	for cb in _cum_through_listeners.duplicate():
		cb.call(penetrable)

func add_dick_set(new_set: DickSet) -> void:
	dicks.append(new_set)
	new_set.descriptor = self

func remove_dick_set(index: int) -> void:
	if index >= 0 and index < dicks.size():
		dicks[index].destroy()
		dicks.remove_at(index)

func clear_all_dicks() -> void:
	for set in dicks:
		if set != null:
			set.destroy()
	dicks.clear()

# ── Internal: PenetrationTech guards ─────────────────────────────────────────

func _add_ignore_penetrable(set, penetratable) -> void:
	if set == null or set.dick == null or not is_instance_valid(set.dick):
		return
	if set.dick.has_method("add_ignore_penetrable"):
		set.dick.add_ignore_penetrable(penetratable)

func _remove_ignore_penetrable(set, penetratable) -> void:
	if set == null or set.dick == null or not is_instance_valid(set.dick):
		return
	if set.dick.has_method("remove_ignore_penetrable"):
		set.dick.remove_ignore_penetrable(penetratable)

func _register_listener(set, k: Node3D) -> void:
	# C#: set.dick.listeners.Add(new KoboldDickListener(k, set))
	var listener := KoboldDickListener.new(k, set)
	set.listener = listener
	if set.dick == null or not is_instance_valid(set.dick):
		return
	if "listeners" in set.dick:
		set.dick.listeners.append(listener)
	elif set.dick.has_signal("penetration_start"):
		# TODO(penetration): the stub Penetrator has no listener list and no
		# depth-change events; route start events so the listener at least
		# tracks penetration state. Replace with the real listener API.
		set.dick.connect("penetration_start", listener.on_penetration_start)

func _unregister_listener(set) -> void:
	if set == null or set.listener == null:
		return
	if set.dick != null and is_instance_valid(set.dick) \
			and set.dick.has_signal("penetration_start") \
			and set.dick.is_connected("penetration_start", set.listener.on_penetration_start):
		set.dick.disconnect("penetration_start", set.listener.on_penetration_start)
	set.listener = null

func _try_get_penetrable(dick) -> Node:
	# C#: set.dick.TryGetPenetrable(out Penetrable hole)
	# TODO(penetration): the stub takes a broken "out param"; the penetrated
	# hole is only reachable through its private field. Adapt when real.
	if dick == null or not is_instance_valid(dick) or not dick.has_method("try_get_penetrable"):
		return null
	var inserted: bool = bool(dick.try_get_penetrable(null))
	if not inserted:
		return null
	var hole = dick.get("_penetrated_hole")
	if hole is Node:
		return hole
	return null

# ── Internal: GameObject SetActive / animator parity ─────────────────────────

func _set_game_object_active(node, active: bool) -> void:
	# C# GameObject.SetActive — closest Godot mapping: stop processing and hide.
	if node == null or not is_instance_valid(node):
		return
	if node is Node:
		node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if (node is Node3D) or (node is CanvasItem):
		node.visible = active

func _get_display_animator(k: Node3D):
	# C#: k.GetComponent<CharacterDescriptor>().GetDisplayAnimator()
	if k == null:
		return null
	for child in k.find_children("*", "CharacterDescriptor", true, false):
		if child.has_method("get_display_animator"):
			return child.get_display_animator()
	return null

func _get_animator_active(animator) -> bool:
	if animator == null:
		return false
	if "playback_active" in animator:
		return bool(animator.playback_active)
	if "enabled" in animator:
		return bool(animator.enabled)
	return true

func _set_animator_active(animator, active: bool) -> void:
	# C# Animator.enabled toggling (forces re-evaluation while reparenting).
	if animator == null:
		return
	if "playback_active" in animator:
		animator.playback_active = active
	elif "enabled" in animator:
		animator.enabled = active

func _time_now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _dick_tip_position(set) -> Vector3:
	if set != null and set.dick != null and is_instance_valid(set.dick) and set.dick is Node3D:
		return set.dick.global_position
	return global_position

# ── Internal: cum blendshape pulse (C# CumRoutine inner loops) ───────────────

func _collect_cum_blendshape_targets(set) -> Array:
	# C# iterates set.dick.GetTargetRenderers() and collects the mesh blend
	# shapes whose name starts with "cum" (sorted). Returns an array of
	# { "instance": MeshInstance3D, "indices": PackedInt32Array } targets.
	var renderers: Array = []
	if set.dick != null and is_instance_valid(set.dick) and set.dick.has_method("get_target_renderers"):
		# TODO(penetration): GetTargetRenderers is not on the stub Penetrator.
		for entry in set.dick.get_target_renderers():
			if entry is MeshInstance3D:
				renderers.append(entry)
			elif entry is Dictionary and entry.get("renderer") is MeshInstance3D:
				renderers.append(entry["renderer"])
	if renderers.is_empty():
		# TODO(penetration): stub fallback — C# renders come from the
		# Penetrator's renderer masks; search the container subtree (which
		# contains the penetrator node), else the dick subtree.
		var root: Node = set.dick_container if (set.dick_container != null and is_instance_valid(set.dick_container)) else set.dick
		if root != null:
			renderers = root.find_children("*", "MeshInstance3D", true, false)
	var targets: Array = []
	for r in renderers:
		if r == null or not (r is MeshInstance3D):
			continue
		var mesh: ArrayMesh = r.mesh as ArrayMesh
		if mesh == null:
			continue
		var named: Array = []  # [name, index] pairs, sorted by name (C# Sort())
		for j in range(mesh.get_blend_shape_count()):
			var blend_shape_name: String = mesh.get_blend_shape_name(j)
			if blend_shape_name.to_lower().begins_with("cum"):
				named.append([blend_shape_name, j])
		if named.is_empty():
			continue
		named.sort_custom(func(a, b): return str(a[0]) < str(b[0]))
		var indices := PackedInt32Array()
		for pair in named:
			indices.append(int(pair[1]))
		targets.append({"instance": r, "indices": indices})
	return targets

func _apply_cum_blendshapes(targets: Array, t: float) -> void:
	# t < 0 resets every cum blendshape to 0 (C# post-pulse reset pass);
	# otherwise animate the eased pulse train (C# per-frame pass).
	for target in targets:
		var instance: MeshInstance3D = target["instance"]
		if instance == null or not is_instance_valid(instance):
			continue
		var indices: PackedInt32Array = target["indices"]
		if t < 0.0:
			for idx in indices:
				instance.set_blend_shape_value(idx, 0.0)
			continue
		var step_size := 1.0 / float(indices.size() + 1)
		for j in range(indices.size()):
			# C#: Mathf.Clamp01(Easing.Cubic.InOut(1f-(Mathf.Abs(t-stepSize*(j+1))*4f))) * 100f
			# Godot blend shape weights are 0..1 (Unity uses 0..100).
			var easing_stage: float = clampf(
				Easing.Cubic.InOut(1.0 - absf(t - step_size * (j + 1.0)) * 4.0),
				0.0, 1.0)
			instance.set_blend_shape_value(indices[j], easing_stage)

# ── Internal: fluids (C# Mozzarella / PaintDecal branches) ───────────────────

func _spawn_cum_mozzarella(set, volume_per_pulse: float) -> void:
	# C#: MozzarellaPool.instance.TryInstantiate(...) — this port spawns the
	# scene directly (same pattern as InflatorPump).
	var alloc := ReagentContents.new()
	var cum_reagent = ReagentDatabase.try_get_asset("Cum")
	if cum_reagent != null and cum_reagent.has_method("get_reagent"):
		alloc.add_mix(cum_reagent.get_reagent(volume_per_pulse))
	var mozzarella_scene: PackedScene = load("res://Mozzarella.tscn")
	if mozzarella_scene == null:
		return
	var mozzarella = mozzarella_scene.instantiate()
	var root := get_tree().current_scene if get_tree() != null else null
	if root == null:
		mozzarella.queue_free()
		return
	root.add_child(mozzarella)
	if mozzarella.has_method("set_volume_multiplier"):
		mozzarella.set_volume_multiplier(alloc.get_volume() * 2.0)
	if mozzarella.has_method("set_line_color"):
		mozzarella.set_line_color(alloc.get_color())
	if mozzarella.has_method("set_follow_penetrator") and set.dick is Node3D and is_instance_valid(set.dick):
		mozzarella.set_follow_penetrator(set.dick)
	if "hit_callback" in mozzarella:
		# C# mozzarella.hitCallback += ... — the callback shares `alloc` (it is
		# drained by each Spill, just like the C# closure).
		mozzarella.hit_callback = _on_cum_mozzarella_hit.bind(set, alloc)
	if mozzarella.has_method("play"):
		mozzarella.play()

func _on_cum_mozzarella_hit(hit: Dictionary, set, alloc: ReagentContents) -> void:
	# C# mozzarella.hitCallback(hit, startPos, dir, length, volume)
	if attached_kobold == null or not is_instance_valid(attached_kobold):
		return
	if attached_kobold.has_method("is_multiplayer_authority") and attached_kobold.is_multiplayer_authority():
		var container = _find_reagent_container_ancestor(hit.get("collider"))
		if container != null:
			# TODO(rpc): C# BitBuffer + photonView.RPC(AddMixRPC, RpcTarget.All, ...).
			_send_container_mix(container, alloc.spill(alloc.get_volume() * 0.1))
	if set.cum_splat_projector_material != null:
		if alloc.get_volume() > 0.0 and set.cum_splat_projector_material is BaseMaterial3D:
			(set.cum_splat_projector_material as BaseMaterial3D).albedo_color = alloc.get_color()
		_render_splat_decal(set, hit)

func _send_container_mix(container, contents: ReagentContents) -> void:
	# Shared RPC/local mix used by both cum branches (C# AddMixRPC calls).
	if container == null or contents == null:
		return
	if not (container.has_method("add_mix_rpc") or container.has_method("add_mix")):
		return
	if multiplayer != null and multiplayer.has_peer():
		# TODO(rpc): C# passes the photon ViewID; this port passes the instance id
		# (same convention as Kobold._try_inject_love_into_nearby_heart).
		container.add_mix_rpc.rpc(contents.save(), attached_kobold.get_instance_id(), GenericReagentContainer.InjectType.INJECT)
	elif container.has_method("add_mix"):
		container.add_mix(contents, GenericReagentContainer.InjectType.INJECT)

func _find_reagent_container_ancestor(node) -> Node:
	# C# GetComponentInParent<GenericReagentContainer>()
	var n = node
	while n != null:
		if n is GenericReagentContainer:
			return n
		if n is Object and n.has_method("add_mix_rpc") and n.has_method("add_mix"):
			return n
		n = n.get_parent() if n is Node else null
	return null

func _render_splat_decal(set, hit: Dictionary) -> void:
	# C# PaintDecal.RenderDecalForCollider — Decal node pattern (InflatorPump).
	if get_tree() == null:
		return
	var decal := Decal.new()
	decal.material_override = set.cum_splat_projector_material
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var volume: float = maxf(float(hit.get("volume", 1.0)), 0.05)
	decal.size = Vector3.ONE * clampf(volume * 4.0, 0.1, 8.0)
	get_tree().current_scene.add_child(decal)
	decal.global_position = hit.get("position", global_position) - normal * 0.1
	if normal != Vector3.ZERO:
		decal.look_at(decal.global_position + normal, Vector3.UP)
	decal.rotation_degrees.z = randf_range(-180.0, 180.0)

func _paint_hole_decal(set, hole) -> void:
	# C# PaintDecal.RenderDecalInSphere(holePos, lossyScale.x * 0.25f, ...) —
	# approximated with an oriented Decal at the hole entrance.
	# TODO(penetration): sphere-mask decal + hole tangent orientation need the
	# real Penetrable spline; use the hole node's transform instead.
	if get_tree() == null or not (hole is Node3D) or set.cum_splat_projector_material == null:
		return
	var decal := Decal.new()
	decal.material_override = set.cum_splat_projector_material
	var radius := 0.25
	if set.dick is Node3D and is_instance_valid(set.dick):
		radius = maxf(set.dick.global_transform.basis.get_scale().x * 0.25, 0.05)
	decal.size = Vector3.ONE * radius * 2.0
	get_tree().current_scene.add_child(decal)
	decal.global_position = hole.global_position
	var tangent: Vector3 = -hole.global_transform.basis.z
	if tangent != Vector3.ZERO:
		decal.look_at(decal.global_position + tangent, Vector3.UP)

# ── Internal: port-glue scene discovery ──────────────────────────────────────

func _discover_sets_from_children() -> void:
	# Port glue (no C# counterpart — Unity fills `dicks` from serialized prefab
	# data). Build one DickSet per direct child that carries a Penetrator, and
	# classify the Inflatable nodes by name. Scene-provided data always wins
	# because this only runs while `dicks` is empty.
	for child in get_children():
		if not (child is Node3D):
			continue
		var penetrator: Node3D = null
		if child is Penetrator:
			penetrator = child
		else:
			for candidate in child.find_children("*", "Penetrator", true, false):
				penetrator = candidate
				break
		if penetrator == null:
			continue
		var set := DickSet.new()
		set.dick_container = child
		set.dick = penetrator
		set.attach_point = WearableEquipment.AttachPoint.GENITALS
		set.attach_position = child.position
		for node in child.find_children("*", "Node", true, false):
			if node == null or not (node is Object) or not node.has_method("set_size"):
				continue
			var n := str(node.name).to_lower()
			if n.contains("ball") and set.ball_size_inflater == null:
				set.ball_size_inflater = node
			elif n.contains("boner") and set.boner_inflater == null:
				set.boner_inflater = node
			elif n.contains("dick") and set.dick_size_inflater == null:
				set.dick_size_inflater = node
		add_dick_set(set)
