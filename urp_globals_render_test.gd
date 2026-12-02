extends SceneTree
## End-to-end render proof for the URPGlobals autoload (opt-in: needs Xvfb + a GL
## driver — run via tools/test_urp_globals_render.sh, NOT part of run_gates.sh).
##
## Renders a quad whose shader outputs _MainLightPosition as color, driven by the
## REAL autoload (instantiated from the shipped script), and asserts the pixels:
##   phase 1: no lights in the scene -> k_DefaultLightPosition (0,0,1) -> blue
##   phase 2: one DirectionalLight3D with basis.z=+X -> (1,0,0) -> red
## Only 0.0/1.0 components are used so the check is color-space agnostic.

const URP = preload("res://KoboldKare/Scripts/URPGlobals.gd")

var frames := 0
var phase := 0

func center_pixel() -> Color:
	var img := get_root().get_texture().get_image()
	return img.get_pixel(img.get_width() / 2, img.get_height() / 2)

func _init() -> void:
	var urp = URP.new()
	get_root().add_child(urp)   # _ready registers the globals

	var sh = Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nglobal uniform vec4 _MainLightPosition;\nvoid fragment() { ALBEDO = _MainLightPosition.rgb; }"
	var mat = ShaderMaterial.new()
	mat.shader = sh
	var quad = MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.material_override = mat
	var cam = Camera3D.new()
	cam.position = Vector3(0, 0, 1.5)
	cam.current = true
	var n3 = Node3D.new()
	n3.add_child(quad)
	n3.add_child(cam)
	get_root().add_child(n3)

func _process(_d) -> bool:
	frames += 1
	if frames == 10 and phase == 0:
		var px := center_pixel()
		print("PHASE1_DEFAULT pixel=", px)
		if not (absf(px.r) < 0.001 and absf(px.g) < 0.001 and absf(px.b - 1.0) < 0.001):
			print("URPGLOBALS RENDER FAIL: phase 1 expected blue (0,0,1)")
			quit(1)
			return true
		# Add the main light: basis.z=+X means the light travels toward -X,
		# so _MainLightPosition.xyz = +X (red).
		var dl = DirectionalLight3D.new()
		dl.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(0, 3, 0))
		get_root().add_child(dl)
		phase = 1
	elif frames == 20 and phase == 1:
		var px := center_pixel()
		print("PHASE2_DIRLIGHT pixel=", px)
		if not (absf(px.r - 1.0) < 0.001 and absf(px.g) < 0.001 and absf(px.b) < 0.001):
			print("URPGLOBALS RENDER FAIL: phase 2 expected red (1,0,0)")
			quit(1)
			return true
		print("URPGLOBALS RENDER PASS")
		quit(0)
		return true
	return false