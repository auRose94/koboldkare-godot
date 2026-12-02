extends Node

## DEV WIND VALUES: the game's own wind system doesn't feed these globals yet
## — non-zero so tree/leaf sway is visible. Move to 0.0 (or live-feed from
## gameplay) once the real wind system drives them. Runtime shader-visible
## defaults also live in project.godot [shader_globals] (kept in sync).
const WIND_DEV := {
	"_WindStrength": 0.35,
	"_RandomWindOffset": 0.4,
	"_WindPulse": 0.8,
	"_WindDirection": 35.0,
	"_WindTurbulence": 0.35,
}
## URP-style global shader uniforms for Godot 4 — a drop-in source of the URP
## shader globals that KoboldKare's Unity shaders read, so ASE->Godot ports can
## use the Unity names verbatim (`global uniform vec4 _MainLightPosition;` etc.)
## instead of hand-wiring a per-material uniform from GDScript every frame.
##
## Globals registered (all vec4, matching URP's float4 declarations; ASE reads
## .xyz where Unity's declaration is float3):
##
##   _MainLightPosition    xyz = unit vector pointing TOWARD the main light
##                         (directional, w=0) or the light's world position
##                         (punctual, w=1); no main light -> k_DefaultLightPosition
##                         (0,0,1,0). URP source: UniversalRenderPipelineCore.cs:820
##                         InitializeLightConstants_Common (directional = -GetColumn(2)).
##                         Godot wiring: DirectionalLight3D emits along -Z ("Light is
##                         emitted in the -Z direction of the node's global basis"),
##                         so +basis.z points back toward the light == Unity's negated
##                         z-column.
##   _WorldSpaceLightPos0  Legacy Built-in-RP name for the same value (some ASE
##                         exports read it); kept in sync with _MainLightPosition.
##   _WorldSpaceCameraPos  xyz = active camera's world position.
##   _ProjectionParams     (1, near, far, 1/far) of the active camera.
##   _ScreenParams         (width, height, 1+1/width, 1+1/height) of the root
##                         viewport (Unity computes these per-camera; the root
##                         viewport is the practical equivalent here).
##   _Time                 (t/20, t, 2t, 3t) — UnityInput.hlsl:40.
##   _SinTime / _CosTime   (sin(t/8), sin(t/4), sin(t/2), sin(t)) and the cos
##                         equivalent — UnityInput.hlsl:41-42.
##   _TimeParameters       (t, sin(t), cos(t)) — x is RAW SECONDS, not _Time.x!
##                         UnityInput.hlsl:44 (WaterSample's foam flipbook and
##                         Bouncy's bounce read _TimeParameters.x).
##   _SinTime / _CosTime   sin/cos of each _Time component.
##
## Usage in a .gdshader:
##     global uniform vec4 _MainLightPosition;
##     ...
##     vec3 lightDir = mix(_MainLightPosition.xyz,
##                         (_WorldSpaceCameraPos.xyz - _MainLightPosition.xyz),
##                         _MainLightPosition.w);
## (No per-material wiring — this autoload feeds every material each frame.)
##
## Editor note: autoloads do not run in the editor, so materials using these
## globals preview BLACK in the editor viewport (console warning: "Shader uses
## global parameter '...' ... Material will not display correctly") until the
## game runs. Cosmetic only; an EditorPlugin could pre-register the same globals
## for editor preview if that ever matters.
##
## Main-light selection (URP picks the brightest main-light-eligible light):
##   1. main_light_override NodePath, when set and resolving to a Node3D
##   2. DirectionalLight3D with the highest light_energy
##   3. OmniLight3D / SpotLight3D with the highest light_energy (punctual main)
##   4. none -> k_DefaultLightPosition (0,0,1,0)
##
## Pause behavior: default pausable processing — while the tree is paused the
## globals freeze, which matches Unity (timeScale 0 freezes _Time) and keeps
## camera/light values consistent with the frozen frame.

## Optional override for the main light (NodePath from this autoload).
@export var main_light_override: NodePath = NodePath()

## The main light resolved last frame (read-only in practice).
var main_light: Node3D = null

## Register every global with its default. Idempotent: safe to call repeatedly
## (autoload _ready, tests, or an EditorPlugin later) — existing entries are
## left untouched.
static func register_global_parameters() -> void:
	if not Engine.is_editor_hint():
		# RUNTIME: global_shader_parameter_add/get_list/get are EDITOR-ONLY
		# (material_storage.cpp errors and no-ops outside the editor). At
		# runtime the globals come from the [shader_globals] section in
		# project.godot; the per-frame _update_globals() set() calls are the
		# supported runtime API.
		return
	var defaults := {
		"_MainLightPosition": Vector4(0.0, 0.0, 1.0, 0.0),   # k_DefaultLightPosition
		"_WorldSpaceLightPos0": Vector4(0.0, 0.0, 1.0, 0.0),
		"_WorldSpaceCameraPos": Vector4(0.0, 0.0, 0.0, 1.0),
		"_ProjectionParams": Vector4(1.0, 0.05, 1000.0, 0.001),
		"_ScreenParams": Vector4(1.0, 1.0, 2.0, 2.0),
		"_Time": Vector4(0.0, 0.0, 0.0, 0.0),
		"_TimeParameters": Vector4(0.0, 0.0, 0.0, 0.0),
		"_SinTime": Vector4(0.0, 0.0, 0.0, 0.0),
		"_CosTime": Vector4(1.0, 1.0, 1.0, 1.0),
	}
	if not Engine.is_editor_hint():
		return
	var existing := {}
	for name in RenderingServer.global_shader_parameter_get_list():
		existing[str(name)] = true
	for name in defaults:
		if not existing.has(name):
			RenderingServer.global_shader_parameter_add(
				name, RenderingServer.GLOBAL_VAR_TYPE_VEC4, defaults[name])
	# Game-fed wind globals (Bark/Leafs URP tree sway) — Unity
	# Shader.SetGlobalFloat equivalents. Editor registration uses WIND_DEV;
	# at runtime the shader-visible defaults live in project.godot
	# [shader_globals] (also set to the dev values).
	for name in WIND_DEV:
		if not existing.has(name):
			RenderingServer.global_shader_parameter_add(
				name, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, WIND_DEV[name])

## Pure helpers (static so tests can verify the math without a live tree).

## _MainLightPosition for a given light node (see header for the semantics).
static func main_light_position(light: Node) -> Vector4:
	if light is DirectionalLight3D:
		# Godot emits along -Z, so +basis.z points back toward the light.
		var z := (light as Node3D).global_transform.basis.z.normalized()
		return Vector4(z.x, z.y, z.z, 0.0)
	if light is Node3D:
		var p: Vector3 = (light as Node3D).global_position
		return Vector4(p.x, p.y, p.z, 1.0)
	return Vector4(0.0, 0.0, 1.0, 0.0)

## _Time / _TimeParameters layout: (t/20, t, 2t, 3t).
static func time_params(t: float) -> Vector4:
	return Vector4(t / 20.0, t, t * 2.0, t * 3.0)

## _TimeParameters layout: (t, sin(t), cos(t)) — x is RAW SECONDS (UnityInput.hlsl:44).
static func time_parameters(t: float) -> Vector4:
	return Vector4(t, sin(t), cos(t), 0.0)

## _SinTime layout: sin(t/8), sin(t/4), sin(t/2), sin(t).
static func sin_time_params(t: float) -> Vector4:
	return Vector4(sin(t / 8.0), sin(t / 4.0), sin(t / 2.0), sin(t))

## _CosTime layout: cos(t/8), cos(t/4), cos(t/2), cos(t).
static func cos_time_params(t: float) -> Vector4:
	return Vector4(cos(t / 8.0), cos(t / 4.0), cos(t / 2.0), cos(t))

## _ProjectionParams: (1, near, far, 1/far).
static func projection_params(cam: Camera3D) -> Vector4:
	return Vector4(1.0, cam.near, cam.far, 1.0 / cam.far)

## _ScreenParams: (w, h, 1+1/w, 1+1/h).
static func screen_params(size: Vector2i) -> Vector4:
	var w := maxf(float(size.x), 1.0)
	var h := maxf(float(size.y), 1.0)
	return Vector4(w, h, 1.0 + 1.0 / w, 1.0 + 1.0 / h)

func _ready() -> void:
	register_global_parameters()
	_update_globals()

func global_shader_parameter_get_safe(name: String) -> String:
	var v = RenderingServer.global_shader_parameter_get(name)
	return "NULL" if v == null else str(v)

func _process(_delta: float) -> void:
	_update_globals()

func _update_globals() -> void:
	var t := float(Time.get_ticks_msec()) / 1000.0
	RenderingServer.global_shader_parameter_set("_Time", time_params(t))
	RenderingServer.global_shader_parameter_set("_TimeParameters", time_parameters(t))
	RenderingServer.global_shader_parameter_set("_SinTime", sin_time_params(t))
	RenderingServer.global_shader_parameter_set("_CosTime", cos_time_params(t))

	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var cp: Vector3 = cam.global_position
		RenderingServer.global_shader_parameter_set(
			"_WorldSpaceCameraPos", Vector4(cp.x, cp.y, cp.z, 1.0))
		RenderingServer.global_shader_parameter_set("_ProjectionParams", projection_params(cam))
	RenderingServer.global_shader_parameter_set(
		"_ScreenParams", screen_params(get_viewport().get_visible_rect().size))

	main_light = _resolve_main_light()
	var lp := main_light_position(main_light)
	RenderingServer.global_shader_parameter_set("_MainLightPosition", lp)
	RenderingServer.global_shader_parameter_set("_WorldSpaceLightPos0", lp)
	# Wind globals (dev values; see project.godot [shader_globals] + WIND_DEV
	# below) — set() is the supported runtime API (add/get_list/get are
	# editor-only).
	for wname in WIND_DEV:
		RenderingServer.global_shader_parameter_set(wname, WIND_DEV[wname])

func _resolve_main_light() -> Node3D:
	if not main_light_override.is_empty():
		var n := get_node_or_null(main_light_override)
		if n is Node3D:
			return n
	# Directional lights win over punctual (matches URP in practice: the sun is
	# virtually always the main light); brightest of each kind by light_energy.
	# Search from the tree root: scene lights are siblings of this autoload, not
	# children, so find_children on this node would never see them.
	var root := get_tree().root
	var best_dir: DirectionalLight3D = null
	for n in root.find_children("*", "DirectionalLight3D", true, false):
		var d := n as DirectionalLight3D
		if best_dir == null or d.light_energy > best_dir.light_energy:
			best_dir = d
	if best_dir != null:
		return best_dir
	var best_punct: Light3D = null
	for n in root.find_children("*", "Light3D", true, false):
		if n is OmniLight3D or n is SpotLight3D:
			var l := n as Light3D
			if best_punct == null or l.light_energy > best_punct.light_energy:
				best_punct = l
	if best_punct != null:
		return best_punct
	return null