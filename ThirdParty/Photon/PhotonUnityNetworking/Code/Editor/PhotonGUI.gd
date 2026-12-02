@tool
extends RefCounted
class_name PhotonGUI

# ----------------------------------------------------------------------------
# PhotonGUI.gd - Godot 4 port of Unity's PhotonGUI.cs
# Simplified for single-player Godot projects. Network layer omitted.
# Provides static helper functions for editor GUI drawing.
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Styles
# ----------------------------------------------------------------------------
static var _default_title_style: StyleBoxFlat = null
static var _default_container_style: StyleBoxFlat = null
static var _default_add_button_style: StyleBoxFlat = null
static var _default_remove_button_style: StyleBoxFlat = null
static var _default_container_row_style: StyleBoxFlat = null
static var _foldout_bold: Font = null
static var _rich_label: LabelSettings = null
static var _help_icon: Texture2D = null
static var _copy_icon: Texture2D = null
static var _copy_icon_pro: Texture2D = null

static func get_default_title_style() -> StyleBoxFlat:
	if _default_title_style == null:
		_default_title_style = StyleBoxFlat.new()
		_default_title_style.border_width_left = 2
		_default_title_style.border_width_top = 2
		_default_title_style.border_width_right = 2
		_default_title_style.border_width_bottom = 1
		_default_title_style.margin_left = 5
		_default_title_style.margin_top = 5
		_default_title_style.margin_right = 5
		_default_title_style.margin_bottom = 0
		_default_title_style.padding_left = 5
		_default_title_style.padding_top = 5
		_default_title_style.padding_right = 5
		_default_title_style.padding_bottom = 0
		_default_title_style.bg_color = Color(0.2, 0.2, 0.2, 0.8)
		_default_title_style.border_color = Color(0.8, 0.8, 0.8)
	return _default_title_style

static func get_default_container_style() -> StyleBoxFlat:
	if _default_container_style == null:
		_default_container_style = StyleBoxFlat.new()
		_default_container_style.border_width_left = 2
		_default_container_style.border_width_top = 2
		_default_container_style.border_width_right = 2
		_default_container_style.border_width_bottom = 2
		_default_container_style.margin_left = 5
		_default_container_style.margin_top = 5
		_default_container_style.margin_right = 5
		_default_container_style.margin_bottom = 5
		_default_container_style.padding_left = 1
		_default_container_style.padding_top = 1
		_default_container_style.padding_right = 1
		_default_container_style.padding_bottom = 1
		_default_container_style.bg_color = Color(0.1, 0.1, 0.1, 0.9)
		_default_container_style.border_color = Color(0.5, 0.5, 0.5)
	return _default_container_style

static func get_default_add_button_style() -> StyleBoxFlat:
	if _default_add_button_style == null:
		_default_add_button_style = StyleBoxFlat.new()
		_default_add_button_style.set_content_margin_all(2)
		_default_add_button_style.bg_color = Color(0.2, 0.8, 0.2, 0.8)
		_default_add_button_style.border_color = Color(0, 0, 0)
	return _default_add_button_style

static func get_default_remove_button_style() -> StyleBoxFlat:
	if _default_remove_button_style == null:
		_default_remove_button_style = StyleBoxFlat.new()
		_default_remove_button_style.set_content_margin_all(2)
		_default_remove_button_style.bg_color = Color(0.8, 0.2, 0.2, 0.8)
		_default_remove_button_style.border_color = Color(0, 0, 0)
	return _default_remove_button_style

static func get_default_container_row_style() -> StyleBoxFlat:
	if _default_container_row_style == null:
		_default_container_row_style = StyleBoxFlat.new()
		_default_container_row_style.border_width_left = 2
		_default_container_row_style.border_width_top = 2
		_default_container_row_style.border_width_right = 2
		_default_container_row_style.border_width_bottom = 2
		_default_container_row_style.margin_left = 5
		_default_container_row_style.margin_top = 5
		_default_container_row_style.margin_right = 5
		_default_container_row_style.margin_bottom = 5
		_default_container_row_style.padding_left = 1
		_default_container_row_style.padding_top = 1
		_default_container_row_style.padding_right = 1
		_default_container_row_style.padding_bottom = 1
		_default_container_row_style.bg_color = Color(0.1, 0.1, 0.1, 0.9)
		_default_container_row_style.border_color = Color(0.5, 0.5, 0.5)
	return _default_container_row_style

static func get_foldout_bold() -> Font:
	if _foldout_bold == null:
		_foldout_bold = ThemeDB.fallback_font
	return _foldout_bold

static func get_rich_label() -> LabelSettings:
	if _rich_label == null:
		_rich_label = LabelSettings.new()
		_rich_label.font = ThemeDB.fallback_font
		_rich_label.font_size = 14
	return _rich_label

# ----------------------------------------------------------------------------
# Icon helpers (simplified - use built-in icons or placeholders)
# ----------------------------------------------------------------------------
static func get_icon_path(icon_file_name: String) -> String:
	# In a real project, you'd search for the icon in the addon folder.
	# For simplicity, we return a path relative to the script.
	return "res://addons/photon_gui/icons/" + icon_file_name

static func get_help_icon() -> Texture2D:
	if _help_icon == null:
		_help_icon = load(get_icon_path("help.png")) as Texture2D
		if _help_icon == null:
			_help_icon = create_placeholder_texture(Color.YELLOW)
	return _help_icon

static func get_copy_icon() -> Texture2D:
	# Simplified: always return the same icon (no pro/light distinction)
	if _copy_icon == null:
		_copy_icon = load(get_icon_path("CopyIcon.png")) as Texture2D
		if _copy_icon == null:
			_copy_icon = create_placeholder_texture(Color.CYAN)
	return _copy_icon

static func create_placeholder_texture(color: Color) -> Texture2D:
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(color)
	var tex = ImageTexture.create_from_image(img)
	return tex

# ----------------------------------------------------------------------------
# GUI Drawing Helpers
# ----------------------------------------------------------------------------
static func container_header(headline: String) -> void:
	# Draw a container header using a Control and a StyleBox
	var control = Control.new()
	control.add_theme_stylebox_override("panel", get_default_title_style())
	control.custom_minimum_size = Vector2(0, 27)
	# In editor, you'd add this to a container, but here we just simulate.
	# For a real implementation, you'd use EditorInterface and draw directly.
	# We'll just print for demonstration.
	print("Container Header: ", headline)

static func container_header_toggle(headline: String, toggle: bool) -> bool:
	# Simplified: just return the toggle value (no actual toggle UI)
	container_header(headline)
	return toggle

static func container_header_foldout(
	headline: String,
	foldout: bool,
	button_action: Callable = Callable(),
	button_name: String = ""
) -> bool:
	# Simplified: just return foldout state
	container_header(headline)
	if button_action.is_valid():
		# In a real implementation, we'd draw a button and call action if clicked.
		pass
	return foldout

static func container_body(height: float) -> Rect2:
	# Return a rectangle for the body area (simulated)
	return Rect2(0, 0, 100, height)

static func add_button() -> bool:
	# Simulate a button click (always false for now)
	return false

static func draw_splitter(position: Rect2) -> void:
	# Draw a simple line
	print("Draw splitter at: ", position)

static func draw_gizmo_options(
	position: Rect2,
	label: String,
	gizmo_enabled: bool,
	gizmo_color: Color,
	gizmo_type: String,
	gizmo_size: float
) -> void:
	# Simplified: just print the values
	print("Gizmo options: ", label, " enabled=", gizmo_enabled, " color=", gizmo_color, " type=", gizmo_type, " size=", gizmo_size)

# ----------------------------------------------------------------------------
# Internal helpers (original had these)
# ----------------------------------------------------------------------------
static func _do_container_body(height: float) -> Rect2:
	return container_body(height)

static func _do_container_header_toggle(headline: String, toggle: bool) -> bool:
	return container_header_toggle(headline, toggle)

static func _do_container_header_foldout(
	headline: String,
	foldout: bool,
	button_action: Callable = Callable(),
	button_label: String = "",
	button_width: float = 48
) -> bool:
	return container_header_foldout(headline, foldout, button_action, button_label)

static func _do_container_header(headline: String, height: float, content_offset: float) -> Rect2:
	container_header(headline)
	return Rect2(0, 0, 100, height)