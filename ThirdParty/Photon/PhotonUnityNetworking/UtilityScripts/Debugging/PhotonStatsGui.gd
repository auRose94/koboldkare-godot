extends Node

# Simplified network stats GUI for single-player Godot.
# Toggle with Shift+Tab.

var stats_window_on: bool = true
var stats_on: bool = true
var health_stats_visible: bool = false
var traffic_stats_on: bool = false
var buttons_on: bool = false

# UI references
var canvas_layer: CanvasLayer
var panel: Panel
var stats_label: Label
var health_label: Label
var traffic_label: Label
var buttons_panel: HBoxContainer
var stats_on_button: CheckButton
var reset_button: Button
var log_button: Button
var health_check: CheckButton
var traffic_check: CheckButton
var buttons_check: CheckButton

func _ready() -> void:
	# Create UI
	canvas_layer = CanvasLayer.new()
	add_child(canvas_layer)
	
	panel = Panel.new()
	panel.position = Vector2(0, 100)
	panel.size = Vector2(300, 200)
	canvas_layer.add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.margin_left = 8
	vbox.margin_top = 8
	vbox.margin_right = -8
	vbox.margin_bottom = -8
	panel.add_child(vbox)
	
	# Title label
	var title = Label.new()
	title.text = "Network Stats (Shift+Tab)"
	vbox.add_child(title)
	
	# Stats label (main)
	stats_label = Label.new()
	stats_label.text = "Out 0 | In 0 | Sum 0"
	vbox.add_child(stats_label)
	
	# Health label
	health_label = Label.new()
	health_label.text = "ping: 0ms\nmax ms between send: 0\ndispatch: 0"
	health_label.visible = false
	vbox.add_child(health_label)
	
	# Traffic label
	traffic_label = Label.new()
	traffic_label.text = "Traffic stats:\nIncoming: none\nOutgoing: none"
	traffic_label.visible = false
	vbox.add_child(traffic_label)
	
	# Buttons row
	buttons_panel = HBoxContainer.new()
	vbox.add_child(buttons_panel)
	
	buttons_check = CheckButton.new()
	buttons_check.text = "buttons"
	buttons_check.pressed.connect(_on_buttons_toggled)
	buttons_panel.add_child(buttons_check)
	
	health_check = CheckButton.new()
	health_check.text = "health"
	health_check.pressed.connect(_on_health_toggled)
	buttons_panel.add_child(health_check)
	
	traffic_check = CheckButton.new()
	traffic_check.text = "traffic"
	traffic_check.pressed.connect(_on_traffic_toggled)
	buttons_panel.add_child(traffic_check)
	
	# Stats on toggle and buttons (hidden unless buttons_on)
	stats_on_button = CheckButton.new()
	stats_on_button.text = "stats on"
	stats_on_button.button_pressed = stats_on
	stats_on_button.pressed.connect(_on_stats_on_toggled)
	stats_on_button.visible = false
	vbox.add_child(stats_on_button)
	
	reset_button = Button.new()
	reset_button.text = "Reset"
	reset_button.pressed.connect(_on_reset_pressed)
	reset_button.visible = false
	vbox.add_child(reset_button)
	
	log_button = Button.new()
	log_button.text = "To Log"
	log_button.pressed.connect(_on_log_pressed)
	log_button.visible = false
	vbox.add_child(log_button)
	
	_update_ui()

func _process(_delta: float) -> void:
	# Toggle window with Shift+Tab
	if Input.is_key_pressed(KEY_TAB) and Input.is_key_pressed(KEY_SHIFT):
		stats_window_on = !stats_window_on
		panel.visible = stats_window_on
		if stats_window_on:
			stats_on = true
			_update_ui()

func _update_ui() -> void:
	# Update visibility of dynamic elements
	health_label.visible = health_stats_visible
	traffic_label.visible = traffic_stats_on
	stats_on_button.visible = buttons_on
	reset_button.visible = buttons_on
	log_button.visible = buttons_on
	
	# Update button states
	buttons_check.button_pressed = buttons_on
	health_check.button_pressed = health_stats_visible
	traffic_check.button_pressed = traffic_stats_on
	stats_on_button.button_pressed = stats_on
	
	# Update stats text (placeholder, no network)
	if stats_on:
		stats_label.text = "Out 0 | In 0 | Sum 0\n(No network in single-player)"
	else:
		stats_label.text = "Stats disabled"
	
	if health_stats_visible:
		health_label.text = "ping: 0ms\nmax ms between send: 0\ndispatch: 0"
	
	if traffic_stats_on:
		traffic_label.text = "Traffic stats:\nIncoming: none\nOutgoing: none"

func _on_buttons_toggled() -> void:
	buttons_on = !buttons_on
	_update_ui()

func _on_health_toggled() -> void:
	health_stats_visible = !health_stats_visible
	_update_ui()

func _on_traffic_toggled() -> void:
	traffic_stats_on = !traffic_stats_on
	_update_ui()

func _on_stats_on_toggled() -> void:
	stats_on = !stats_on
	_update_ui()

func _on_reset_pressed() -> void:
	# Reset stats (no-op in single-player)
	stats_on = true
	_update_ui()

func _on_log_pressed() -> void:
	# Log stats to console
	print("Network stats (single-player): no data")