extends Control
## ReagentContentsDisplayUI - Godot 4 port of Unity C# script
## Displays a list of reagents as colored bars with animated widths.

enum TargetType { BELLY, METABOLIZED }

@export var target_contents: TargetType = TargetType.BELLY
@export var volume_to_pixels: float = 1.0
@export var max_width: float = 3000.0
@export var bounce_curve: Curve

var target_kobold: Node
var background: ColorRect
var reagent_bars: Array[ColorRect] = []
var current_tweens: Array[Tween] = []

func _ready() -> void:
	# Set up the background bar (full height, width 0 initially)
	background = ColorRect.new()
	background.color = Color(0.3, 0.3, 0.3, 0.5)
	background.anchor_left = 0.0
	background.anchor_right = 0.0
	background.anchor_top = 0.0
	background.anchor_bottom = 1.0
	background.offset_left = 0
	background.offset_right = 0
	background.offset_top = 0
	background.offset_bottom = 0
	add_child(background)

	# Find the Kobold in parent hierarchy
	target_kobold = _find_kobold(self)
	if not target_kobold:
		push_error("ReagentContentsDisplayUI: No Kobold found in parent chain")
		return

	# Connect to appropriate signals based on target type
	match target_contents:
		TargetType.BELLY:
			if target_kobold.has_signal("belly_contents_changed"):
				target_kobold.belly_contents_changed.connect(_on_contents_changed)
				_on_contents_changed(target_kobold.belly_contents)
			else:
				push_error("Kobold missing signal belly_contents_changed")
		TargetType.METABOLIZED:
			if target_kobold.has_signal("metabolized_contents_changed"):
				target_kobold.metabolized_contents_changed.connect(_on_contents_changed)
				_on_contents_changed(target_kobold.metabolized_contents)
			else:
				push_error("Kobold missing signal metabolized_contents_changed")

func _exit_tree() -> void:
	# Disconnect signals to avoid leaks
	if target_kobold:
		if target_kobold.has_signal("belly_contents_changed"):
			target_kobold.belly_contents_changed.disconnect(_on_contents_changed)
		if target_kobold.has_signal("metabolized_contents_changed"):
			target_kobold.metabolized_contents_changed.disconnect(_on_contents_changed)

func _find_kobold(node: Node) -> Node:
	var current = node
	while current:
		if current is Kobold:
			return current
		current = current.get_parent()
	return null

func _on_contents_changed(contents: ReagentContents) -> void:
	# Kill any active tweens
	for tween in current_tweens:
		tween.kill()
	current_tweens.clear()

	# Remove old bars
	for bar in reagent_bars:
		bar.queue_free()
	reagent_bars.clear()

	# Get and sort reagents
	var reagents: Array = contents.get_reagents() if contents != null else []
	reagents.sort_custom(func(a, b) -> bool:
		return a.id < b.id
	)

	# Create new bars
	for reagent in reagents:
		var bar := ColorRect.new()
		# Set color from database
		var reagent_asset = ReagentDatabase.try_get_asset(reagent.id)
		if reagent_asset != null:
			bar.color = reagent_asset.get_color()
		else:
			bar.color = Color.WHITE
		# Anchor to left, full height
		bar.anchor_left = 0.0
		bar.anchor_right = 0.0
		bar.anchor_top = 0.0
		bar.anchor_bottom = 1.0
		bar.offset_left = 0
		bar.offset_right = 0
		bar.offset_top = 0
		bar.offset_bottom = 0
		add_child(bar)
		reagent_bars.append(bar)

	# Update background to max volume
	var max_volume := contents.get_max_volume()
	_tween_width(background, min(max_volume * volume_to_pixels, max_width))

	# Update each bar width
	for i in range(reagents.size()):
		var target_width = min(reagents[i].volume * volume_to_pixels, max_width)
		_tween_width(reagent_bars[i], target_width)

	# Update self width to total volume
	var total_volume := 0.0
	for r in reagents:
		total_volume += r.volume
	_tween_width(self, min(total_volume * volume_to_pixels, max_width))

func _tween_width(target: Control, target_width: float) -> void:
	var tween := create_tween()
	current_tweens.append(tween)
	var start_width: float = target.size.x
	tween.tween_method(func(t: float) -> void:
		var sample: float = t
		if bounce_curve:
			sample = bounce_curve.sample(t)
		target.size.x = lerpf(start_width, target_width, sample), 0.0, 1.0, 1.0)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_SINE)