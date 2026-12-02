## Ported Unity->Godot runtime feeder for the penetration deformation shader.
## Port of KoboldKare/Packages/com.naelstrof.penetrationtech/Scripts/
## ProceduralDeformation.cs ([ExecuteAlways]) -- the P0 component that FEEDS
## KoboldKare/Shaders/penetration_deform.gdshaderinc its data. Without this
## the (already ported) deformation shader in kobold.gdshader has no data.
##
## UNITY -> GODOT TRANSLATION MAP
##   Unity                                          Here
##   ---------------------------------------------  ------------------------------------------
##   StructuredBuffer<PenetratorData> (4 entries)   _PenetratorData* flattened uniform
##                                                  arrays, packed per slot in
##                                                  _pack_penetrator_data()
##   StructuredBuffer<CatmullSplineData> (4)        _CatmullSplines* flattened uniform
##                                                  arrays, packed by the existing
##                                                  CatmullSpline.pack_curves_for_shader
##                                                  (NOT re-packed here; do not re-pack
##                                                  manually anywhere else)
##   MaterialPropertyBlock.SetBuffer/SetTexture     ShaderMaterial.set_shader_parameter
##                                                  on PER-INSTANCE material slots
##                                                  (see the contract comment on
##                                                  make_unique_materials())
##   material keyword _PENETRATION_DEFORMATION_ON   nothing at runtime: in Godot the
##                                                  consumer gates its own call site
##                                                  (kobold.gdshader's static-switch
##                                                  port calls the include unconditionally)
##   _PENETRATION_DEFORMATION_DETAIL_ON             compile-time only: a detail variant
##                                                  .gdshader must #define it before the
##                                                  include; detail_only below mirrors
##                                                  Unity's runtime half (which map to fetch)
##   OnEnable keyword enable on sharedMaterials     make_unique_materials() (run once)
##   NotifyPenetration (penetrable.penetrationNotify) NotifyPenetration() connected to
##                                                  Penetrable.penetration_notify
##   LateUpdate() binding                           _process with raised process_priority
##                                                  (Godot's closest "run after everyone
##                                                  else updated their curves" analog)
##
## THE PER-INSTANCE MATERIAL CONTRACT (why this exists)
##   Godot has no MaterialPropertyBlock. ShaderMaterial.set_shader_parameter()
##   writes the shared ShaderMaterial RESOURCE, and mesh-level surface
##   materials are shared by every MeshInstance3D using that mesh. Two render
##   targets fed from one shared material would overwrite each other every
##   frame. So:
##     - apply_deformation() binds ONLY to per-instance material slots
##       (material_override + surface_override_material); it never writes
##       mesh-level materials.
##     - make_unique_materials() migrates shared mesh-level materials into
##       duplicated per-instance overrides. Run it once after wiring
##       render_targets.
##   In the editor: give every render target its own ShaderMaterial instance
##   (or just call make_unique_materials() at runtime).
##
## STUB ERA (honest limits until Penetrator/Penetrable are real)
##   - Penetrator.gd is a stub: no get_girth_scale_factor/get_penetrator_angle_offset/
##     get_path yet, get_world_length() returns a constant. Every accessor here is
##     called defensively (has_method / get("_path")) with the direct_* fallback
##     values substituted when the stub can't answer.
##   - Penetrable.gd is a stub: set_penetration_depth() only emits
##     penetration_notify; nothing computes real world distances yet. The feeder
##     accepts DIRECTLY-SET curve/penetrator data (direct_curves /
##     direct_curve_points / direct_* floats) as the fallback path -- which is
##     also the headless test path (tools_test_procedural_deformation.gd).
##   - GirthData.get_girth_map() is being implemented in parallel and returns
##     null today: get_girth_map() is called defensively every apply, and a null
##     binds nothing (the slot keeps whatever texture the material last had --
##     harmless while blend == 0 makes the shader skip the slot).
##   - What the feeder can NOT do yet: real penetration depth (needs
##     Penetrable.SetPenetrationDepth + Penetrator collision push), real girth
##     textures (needs GirthData's native renderer), and the editor UV2/holeT
##     mesh bake (Unity's "Bake All..." -- tracked as TODO in
##     penetration_deform.gdshaderinc's RUNTIME CONTRACT).

class_name ProceduralDeformation
extends Node3D

const CURVE_COUNT := 4

## Slot order matches the shader: X=0, Y=1, Z=2, W=3.
const GIRTH_MAP_NAMES: Array[String] = [
	"_DickGirthMapX",
	"_DickGirthMapY",
	"_DickGirthMapZ",
	"_DickGirthMapW",
]

# -- Inspector wiring (Unity: penetrableTargets / renderTargets lists) --------

## Up to 4 Penetrable nodes. Slot index = array index = shader curve slot
## (uv2.x for slot 0, uv2.y for slot 1, ... -- the baked holeT channels).
@export var penetrable_targets: Array[NodePath] = []
## Up to 4 render targets (MeshInstance3D or any GeometryInstance3D). Each one
## needs its OWN material instance -- see make_unique_materials().
@export var render_targets: Array[NodePath] = []
## Unity's detailOnly flag. See the translation map: the shader-side switch is
## compile-time; this flag selects which map the feeder fetches from GirthData
## (get_detail_map instead of get_girth_map), like Unity's NotifyPenetration.
@export var detail_only := false
## NodePath to a Penetrator (or anything exposing Penetrator-style getters).
## Optional: the direct_* fallbacks below cover everything until Penetrator is
## fully implemented.
@export var penetrator_path: NodePath

# -- Direct data fallback (the test path, and the path until Penetrator /
#    Penetrable are real) ------------------------------------------------------

## Curves fed straight into the shader slots, bypassing Penetrable nodes.
## Slot i -> curve slot i. Takes priority over penetrable_targets[i].
var direct_curves: Array[CatmullSpline] = []

## Authored control points baked into a CatmullSpline on first use (slot i ->
## points i), for when the curve is data instead of a live object.
@export var direct_curve_points: Array[PackedVector3Array] = []

## PenetratorData fallback floats. Defaults give blend == 1 (world distance 0
## <= world dick length 1), so a directly-fed slot deforms by default. These
## feed every slot that has a curve but no resolved Penetrator of its own.
var direct_world_dick_length := 1.0
var direct_world_distance := 0.0
var direct_girth_scale_factor := 1.0
var direct_angle := 0.0

## GirthData refs whose get_girth_map()/get_detail_map() textures are bound to
## _DickGirthMapX..W (slot i -> texture slot i). Called defensively every
## apply: a null result (the GirthData stub today) binds nothing for that slot.
## Object-typed on purpose: the contract is duck-typed (get_girth_map /
## get_detail_map), and NOT compile-linking this file to GirthData.gd keeps the
## feeder loadable while that port is landing in parallel.
var girth_datas: Array[Object] = []

# -- Runtime state ------------------------------------------------------------

var _active_curves: Array[CatmullSpline] = []
var _direct_baked_curves: Array[CatmullSpline] = []
## Per-slot Penetrator written by NotifyPenetration (Unity's data[index]).
var _slot_penetrators: Array[Node] = [null, null, null, null]
## Per-slot world distance pushed by NotifyPenetration; < 0 means "no notify
## yet, use direct_world_distance" (world distances are never negative).
var _slot_distances := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
var _penetrator_node: Node = null
var _warned_no_instance_material := {}
## Nodes we attached NotifyPenetration to (tracked so _exit_tree can detach
## even if penetrable_targets has since been pruned/reordered).
var _connected_penetrables: Array[Node] = []


func _init() -> void:
	# Unity bound in LateUpdate, after every other component had updated the
	# curves. Godot's closest analog: raise process_priority so this node's
	# _process runs after default-priority gameplay nodes.
	process_priority = 100.0


func _ready() -> void:
	_connect_penetrables()


func _exit_tree() -> void:
	_disconnect_penetrables()


func _process(_delta: float) -> void:
	apply_deformation()


# -- Public API (Unity method names kept where sensible) ----------------------

## Unity: LateUpdate's per-frame pack + property-block bind, made public so
## tests (and anything needing deterministic ordering) can drive it directly.
## Packs the flattened _CatmullSplines* / _PenetratorData* uniform arrays and
## applies them, plus the four girth textures, to every render target's
## per-instance materials.
func apply_deformation() -> void:
	if not is_inside_tree():
		return
	# Connect late and idempotently: penetrable_targets is often wired after
	# the node enters the tree (code-built rigs, editor reassigns).
	_connect_penetrables()
	_refresh_active_curves()
	var spline_pack := CatmullSpline.pack_curves_for_shader(_active_curves)
	var penetrator_pack := _pack_penetrator_data()
	for target in _resolve_render_targets():
		var bound := false
		for mat in _instance_materials(target):
			if _apply_pack_to_material(mat, spline_pack, penetrator_pack):
				bound = true
		if not bound and not _warned_no_instance_material.has(target):
			_warned_no_instance_material[target] = true
			push_warning("ProceduralDeformation: render target %s has no per-instance material slot to bind. Godot has no MaterialPropertyBlock; call make_unique_materials() once so targets don't crosstalk through a shared ShaderMaterial." % target.name)


## Godot has NO MaterialPropertyBlock: set_shader_parameter() writes the
## ShaderMaterial RESOURCE, and mesh-level surface materials are shared by
## every MeshInstance3D using that mesh -- two render targets on one shared
## material overwrite each other every frame. This duplicates every target's
## materials into its per-instance override slots (material_override /
## surface_override_material), which is where apply_deformation() binds.
## Run once after wiring render_targets. Returns the number of duplicated
## materials. (Unity's OnEnable/OnValidate keyword-enable step collapses into
## this call on the Godot side.)
func make_unique_materials() -> int:
	var duplicated := 0
	for target in _resolve_render_targets():
		if target.material_override != null:
			target.material_override = target.material_override.duplicate()
			duplicated += 1
		# NOTE: surface overrides are a MeshInstance3D API in Godot 4;
		# material_override above is the only per-instance slot
		# GeometryInstance3D itself carries.
		var mi := target as MeshInstance3D
		if mi == null:
			continue
		var mesh_surfaces := 0
		if mi.mesh != null:
			mesh_surfaces = mi.mesh.get_surface_count()
		for s in mi.get_surface_override_material_count():
			var existing := mi.get_surface_override_material(s)
			if existing != null:
				mi.set_surface_override_material(s, existing.duplicate())
				duplicated += 1
				continue
			# Migrate the shared mesh-level material into a per-instance
			# override (the typical imported-scene case).
			if s < mesh_surfaces:
				var shared: Material = mi.mesh.surface_get_material(s)
				if shared != null:
					mi.set_surface_override_material(s, shared.duplicate())
					duplicated += 1
	_warned_no_instance_material.clear()
	return duplicated


## Unity: AddTargetRenderer(Renderer).
func AddTargetRenderer(target: GeometryInstance3D) -> void:
	if target == null:
		return
	var path := target.get_path()
	if not render_targets.has(path):
		render_targets.append(path)


## Unity: RemoveTargetRenderer(Renderer).
func RemoveTargetRenderer(target: GeometryInstance3D) -> void:
	render_targets.erase(target.get_path())


## Unity: NotifyPenetration(Penetrable, Penetrator, worldSpaceDistanceToPenisRoot,
## SetClipDistanceAction) -- connected to every resolved Penetrable's
## penetration_notify signal. Stores the slot's PenetratorData inputs (the
## per-frame pack re-reads them, so blend re-evaluates when the dick length
## changes) and, like Unity, swaps the girth texture immediately.
func NotifyPenetration(penetrable: Node, penetrator: Node,
		world_space_distance_to_penis_root: float, _clip_action: Callable = Callable()) -> void:
	var index := _find_penetrable_slot(penetrable)
	if index < 0:
		return
	_slot_penetrators[index] = penetrator
	_slot_distances[index] = world_space_distance_to_penis_root
	if penetrator != null and is_instance_valid(penetrator):
		var slot_length := _call_float(penetrator, "get_world_length", direct_world_dick_length)
		if slot_length <= world_space_distance_to_penis_root:
			# Unity bound black/gray placeholder textures here so the old
			# render textures could be freed; resetting the parameter to null
			# (back to the shader default) does the same on our side.
			for target in _resolve_render_targets():
				for mat in _instance_materials(target):
					if mat is ShaderMaterial:
						(mat as ShaderMaterial).set_shader_parameter(GIRTH_MAP_NAMES[index], null)
	apply_deformation()


# -- Packing ------------------------------------------------------------------

## Unity's per-frame data[] + splineData[] -> the flattened uniform dictionary.
## Unused slots stay zeroed; blend == 0 makes the shader skip a slot
## (GetDeformationFromPenetrator's early-out).
func _pack_penetrator_data() -> Dictionary:
	var blend := PackedFloat32Array()
	blend.resize(CURVE_COUNT)
	var world_dick_length := PackedFloat32Array()
	world_dick_length.resize(CURVE_COUNT)
	var world_distance := PackedFloat32Array()
	world_distance.resize(CURVE_COUNT)
	var girth_scale := PackedFloat32Array()
	girth_scale.resize(CURVE_COUNT)
	var angle := PackedFloat32Array()
	angle.resize(CURVE_COUNT)
	var initial_right := PackedVector3Array()
	initial_right.resize(CURVE_COUNT)
	var initial_up := PackedVector3Array()
	initial_up.resize(CURVE_COUNT)
	var hole_sub_curve_count := PackedInt32Array()
	hole_sub_curve_count.resize(CURVE_COUNT)
	for i in CURVE_COUNT:
		var curve := _active_curves[i]
		if curve == null or curve.get_weights().is_empty():
			continue
		var pen := _resolve_penetrator_for_slot(i)
		var slot_length := direct_world_dick_length
		var slot_girth := direct_girth_scale_factor
		var slot_angle := direct_angle
		if pen != null:
			slot_length = _call_float(pen, "get_world_length", direct_world_dick_length)
			slot_girth = _call_float(pen, "get_girth_scale_factor", direct_girth_scale_factor)
			slot_angle = _call_float(pen, "get_penetrator_angle_offset", direct_angle)
		var slot_distance := direct_world_distance if _slot_distances[i] < 0.0 else _slot_distances[i]
		# Unity: blend = worldDistance > worldDickLength ? 0 : 1.
		blend[i] = 0.0 if slot_distance > slot_length else 1.0
		world_dick_length[i] = slot_length
		world_distance[i] = slot_distance
		girth_scale[i] = slot_girth
		angle[i] = slot_angle
		# initialRight = path binormal at t=0; initialUp = cross(forward at
		# t=0, initialRight).normalized -- identical to the C# PenetratorData
		# constructor.
		var right := curve.get_binormal_from_t(0.0)
		initial_right[i] = right
		var forward := curve.get_velocity_from_t(0.0).normalized()
		initial_up[i] = forward.cross(right).normalized()
		# Dead data upstream (the shader never reads it), kept for buffer parity.
		hole_sub_curve_count[i] = curve.get_weights().size()
	return {
		"_PenetratorDataBlend": blend,
		"_PenetratorDataWorldDickLength": world_dick_length,
		"_PenetratorDataWorldDistance": world_distance,
		"_PenetratorDataGirthScaleFactor": girth_scale,
		"_PenetratorDataAngle": angle,
		"_PenetratorDataInitialRight": initial_right,
		"_PenetratorDataInitialUp": initial_up,
		"_PenetratorDataHoleSubCurveCount": hole_sub_curve_count,
	}


# -- Binding ------------------------------------------------------------------

func _apply_pack_to_material(mat: Material, spline_pack: Dictionary, penetrator_pack: Dictionary) -> bool:
	if mat == null or not (mat is ShaderMaterial):
		return false
	var sm := mat as ShaderMaterial
	for key in spline_pack:
		sm.set_shader_parameter(key, spline_pack[key])
	for key in penetrator_pack:
		sm.set_shader_parameter(key, penetrator_pack[key])
	_bind_girth_maps(sm)
	return true


## _DickGirthMapX..W: fetch through GirthData defensively (the parallel port is
## still landing). Null map -> bind nothing for that slot.
func _bind_girth_maps(material: ShaderMaterial) -> void:
	for i in CURVE_COUNT:
		var girth: Object = _resolve_girth_data_for_slot(i)
		if girth == null:
			continue
		var tex: Variant = null
		if detail_only and girth.has_method("get_detail_map"):
			tex = girth.call("get_detail_map")
		elif girth.has_method("get_girth_map"):
			tex = girth.call("get_girth_map")
		if tex is Texture2D:
			material.set_shader_parameter(GIRTH_MAP_NAMES[i], tex)


## ONLY per-instance material slots: material_override + surface_override_material.
## Mesh-level surface materials are deliberately NOT read -- they are shared by
## every instance of the mesh, which is exactly the crosstalk channel that
## Unity's MaterialPropertyBlock existed to avoid. Use make_unique_materials()
## to migrate shared materials into these instance slots.
func _instance_materials(target: GeometryInstance3D) -> Array[Material]:
	var mats: Array[Material] = []
	var override_mat := target.material_override
	if override_mat != null:
		mats.append(override_mat)
	# Surface overrides live on MeshInstance3D in Godot 4 (see
	# make_unique_materials); material_override above covers the rest.
	var mi := target as MeshInstance3D
	if mi != null:
		for s in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(s)
			if m != null:
				mats.append(m)
	return mats


# -- Slot resolution ----------------------------------------------------------

func _resolve_render_targets() -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	if not is_inside_tree():
		return out
	for path in render_targets:
		if path.is_empty():
			continue
		var node := get_node_or_null(path)
		if node is GeometryInstance3D and not out.has(node):
			out.append(node)
	return out


func _refresh_active_curves() -> void:
	_active_curves.clear()
	for i in CURVE_COUNT:
		_active_curves.append(_resolve_curve_for_slot(i))


## Priority: direct_curves[i] -> direct_curve_points[i] (baked once) ->
## penetrable_targets[i] node's spline.
func _resolve_curve_for_slot(index: int) -> CatmullSpline:
	if index < direct_curves.size() and direct_curves[index] != null:
		return direct_curves[index]
	if index < direct_curve_points.size() and not direct_curve_points[index].is_empty():
		while _direct_baked_curves.size() <= index:
			_direct_baked_curves.append(null)
		if _direct_baked_curves[index] == null:
			var baked := CatmullSpline.new()
			baked.set_weights_from_points(direct_curve_points[index])
			_direct_baked_curves[index] = baked
		return _direct_baked_curves[index]
	var penetrable := _resolve_penetrable(index)
	if penetrable != null:
		return _spline_from_node(penetrable)
	return null


## Unity's Penetrable.GetPath() / Penetrator.GetPath() -> CatmullSpline. CAUTION:
## Node.get_path() is the built-in NodePath getter, so the ported classes expose
## the spline as get_spline(); stubs keep it in a `_path` member instead.
func _spline_from_node(node: Node) -> CatmullSpline:
	if node.has_method("get_spline"):
		var splined: Variant = node.call("get_spline")
		if splined is CatmullSpline:
			return splined
	var maybe: Variant = node.get("_path")
	if maybe is CatmullSpline:
		return maybe
	return null


func _resolve_penetrable(index: int) -> Node:
	if index >= penetrable_targets.size() or penetrable_targets[index].is_empty():
		return null
	if not is_inside_tree():
		return null
	return get_node_or_null(penetrable_targets[index])


## The slot's own NotifyPenetration penetrator wins; slot 0 falls back to the
## penetrator_path node.
func _resolve_penetrator_for_slot(index: int) -> Node:
	var slot := _slot_penetrators[index]
	if slot != null and is_instance_valid(slot):
		return slot
	if index == 0:
		if _penetrator_node != null and is_instance_valid(_penetrator_node):
			return _penetrator_node
		_penetrator_node = null
		if is_inside_tree() and not penetrator_path.is_empty():
			_penetrator_node = get_node_or_null(penetrator_path)
		return _penetrator_node
	return null


## Priority: girth_datas[i] -> the slot penetrator's get_girth_data() if the
## eventual Penetrator port grows one.
func _resolve_girth_data_for_slot(index: int) -> Object:
	if index < girth_datas.size() and girth_datas[index] != null:
		return girth_datas[index]
	var pen := _resolve_penetrator_for_slot(index)
	if pen != null and pen.has_method("get_girth_data"):
		var girth: Variant = pen.call("get_girth_data")
		if girth is Object:
			return girth
	return null


func _find_penetrable_slot(penetrable: Node) -> int:
	for i in mini(penetrable_targets.size(), CURVE_COUNT):
		if _resolve_penetrable(i) == penetrable:
			return i
	return -1


func _call_float(source: Object, method: String, fallback: float) -> float:
	if source != null and is_instance_valid(source) and source.has_method(method):
		var value: Variant = source.call(method)
		if value is float or value is int:
			return float(value)
	return fallback


# -- Signal plumbing (Unity: penetrable.penetrationNotify += NotifyPenetration)

func _connect_penetrables() -> void:
	for i in mini(penetrable_targets.size(), CURVE_COUNT):
		var pen := _resolve_penetrable(i)
		if pen != null and pen.has_signal("penetration_notify") \
				and not pen.is_connected("penetration_notify", NotifyPenetration):
			pen.connect("penetration_notify", NotifyPenetration)
			_connected_penetrables.append(pen)


func _disconnect_penetrables() -> void:
	for pen in _connected_penetrables:
		if pen != null and is_instance_valid(pen) \
				and pen.is_connected("penetration_notify", NotifyPenetration):
			pen.disconnect("penetration_notify", NotifyPenetration)
	_connected_penetrables.clear()
