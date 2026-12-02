extends Camera3D
## CameraConfigurationListener
## Listens to settings changes and applies them to the camera and environment.

const ENVIRONMENT_PATH := "res://Assets/KoboldKare/ScriptableObjects/Main Camera Profile.tres"

var env: Environment
var settings_manager: Node

func _ready() -> void:
	# Load environment resource
	if ResourceLoader.exists(ENVIRONMENT_PATH):
		env = load(ENVIRONMENT_PATH)
		if env:
			# Set camera near clip plane
			near = 0.05
			# Assign environment to camera
			self.environment = env
		else:
			push_error("Failed to load environment resource at: " + ENVIRONMENT_PATH)
	else:
		push_error("Environment resource not found at: " + ENVIRONMENT_PATH)

	# Get settings manager (autoload)
	settings_manager = get_node_or_null("/root/SettingsManager")
	if not settings_manager:
		push_error("SettingsManager autoload not found. Camera settings will not be applied.")
		return

	# Connect to settings signals
	settings_manager.connect("anti_aliasing_changed", _on_anti_aliasing_changed)
	settings_manager.connect("screen_brightness_changed", _on_screen_brightness_changed)
	settings_manager.connect("bloom_changed", _on_bloom_changed)
	settings_manager.connect("motion_blur_changed", _on_motion_blur_changed)
	settings_manager.connect("panini_changed", _on_panini_changed)
	settings_manager.connect("depth_of_field_changed", _on_depth_of_field_changed)
	settings_manager.connect("film_grain_changed", _on_film_grain_changed)
	settings_manager.connect("fov_changed", _on_fov_changed)

	# Apply initial values
	_on_anti_aliasing_changed(settings_manager.get_setting("AntiAliasing"))
	_on_screen_brightness_changed(settings_manager.get_setting("ScreenBrightness"))
	_on_bloom_changed(settings_manager.get_setting("Bloom"))
	_on_motion_blur_changed(settings_manager.get_setting("MotionBlur"))
	_on_panini_changed(settings_manager.get_setting("PaniniProjection"))
	_on_depth_of_field_changed(settings_manager.get_setting("DepthOfField"))
	_on_film_grain_changed(settings_manager.get_setting("FilmGrain"))
	_on_fov_changed(settings_manager.get_setting("CameraFOV"))

func _on_anti_aliasing_changed(value: int) -> void:
	if not environment:
		return
	match value:
		0:
			environment.screen_space_aa = 0
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		_:
			# Enable SMAA (low/med/high all map to SMAA; quality is not exposed in Godot)
			environment.screen_space_aa = 0
			# Optionally set MSAA as well (but SMAA is enough)
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED

func _on_screen_brightness_changed(value: float) -> void:
	if not environment:
		return
	environment.adjustment_enabled = true
	environment.adjustment_exposure = value

func _on_bloom_changed(value: int) -> void:
	if not environment:
		return
	environment.glow_enabled = value != 0
	# Optionally set high quality filtering (not directly exposed, but can set threshold)
	# environment.glow_hdr_threshold = 1.0 if value > 1 else 0.8

func _on_motion_blur_changed(value: int) -> void:
	if not environment:
		return
	environment.motion_blur_enabled = value != 0

func _on_panini_changed(value: float) -> void:
	if not environment:
		return
	environment.panini_enabled = value != 0.0
	environment.panini_distance = value
	# Godot doesn't have crop_to_fit; we'll leave it at default

func _on_depth_of_field_changed(value: int) -> void:
	if not environment:
		return
	environment.dof_enabled = value != 0
	# Godot doesn't have a Bokeh mode; we'll just enable

func _on_film_grain_changed(value: int) -> void:
	if not environment:
		return
	environment.grain_enabled = value != 0

func _on_fov_changed(value: float) -> void:
	fov = value