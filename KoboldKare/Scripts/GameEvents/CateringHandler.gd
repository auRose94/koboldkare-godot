extends Node3D
# Ported from Unity's CateringHandler.cs to Godot 4 GDScript.
# Handles catering van events: arrival, rewards, and departure.

@export var morning_event: NodePath
@export var midday_event: NodePath
@export var midnight_event: NodePath
@export var catering_chance: float = 0.15
@export var catering_van: Array[Node3D] = []
@export var catering_van_city: Array[Node3D] = []
@export var caterer_arrives: AudioStream
@export var caterer_leaves: AudioStream
@export var aud: AudioStreamPlayer

var van_arrived: bool = false
var _hurry_up_timer: Timer = null

func _ready():
	# Connect to event signals (assumes the nodes have signals named "morning", "midday", "midnight")
	if morning_event:
		get_node(morning_event).connect("morning", _eval_catering)
	if midday_event:
		get_node(midday_event).connect("midday", _assign_awards)
	if midnight_event:
		get_node(midnight_event).connect("midnight", _leave_immediately)

func _exit_tree():
	# Disconnect signals to avoid leaks
	if morning_event:
		get_node(morning_event).disconnect("morning", _eval_catering)
	if midday_event:
		get_node(midday_event).disconnect("midday", _assign_awards)
	if midnight_event:
		get_node(midnight_event).disconnect("midnight", _leave_immediately)

func _eval_catering(_nothing = null) -> void:
	var rnd = randf()
	if rnd < catering_chance:
		if aud and caterer_arrives:
			aud.stream = caterer_arrives
			aud.play()
		_set_van_visible(catering_van, true)
		_set_van_visible(catering_van_city, false)
		van_arrived = true
		print("Caterer arrived!")

func _assign_awards(_nothing = null) -> void:
	if van_arrived:
		# Start the hurry-up coroutine
		_hurry_up()

func _leave_immediately(_nothing = null) -> void:
	_set_van_visible(catering_van, false)
	_set_van_visible(catering_van_city, true)
	if _hurry_up_timer:
		_hurry_up_timer.stop()
		_hurry_up_timer.queue_free()
		_hurry_up_timer = null
	print("Caterer left; nobody was home!")

func _hurry_up() -> void:
	if not aud.is_playing() and caterer_arrives:
		aud.stream = caterer_arrives
		aud.play()
	print("Caterer is about to leave!")
	# Create a one-shot timer for 20 seconds
	var timer = Timer.new()
	timer.wait_time = 20.0
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(_on_hurry_up_timeout)
	timer.start()
	_hurry_up_timer = timer

func _on_hurry_up_timeout() -> void:
	# Implement rewards logic here: collect items inside van's collider, add money to farm
	var total_value : int = 0
	for part in catering_van:
		if not part:
			continue
		# Assume each van part has an Area3D child named "Area3D" that detects items
		var area := part.get_node_or_null("Area3D")
		if area and area is Area3D:
			for body in area.get_overlapping_bodies():
				# Expect items to expose a method or property "value"
				var val : int = 0
				if body.has_method("get_value"):
					val = body.get_value()
				elif body.has_meta("value"):
					val = int(body.get_meta("value"))
				if val > 0:
					total_value += val
					# Optionally remove the item after collection
					body.queue_free()
	# Add collected money to the farm (assumes a singleton or node named "Farm" with method add_money)
	if total_value > 0:
		var farm = get_tree().root.get_node_or_null("/root/Farm")
		if farm and farm.has_method("add_money"):
			farm.add_money(total_value)
	print("Caterer headed back to the city! Total collected: %d" % total_value)
	_set_van_visible(catering_van, false)
	_set_van_visible(catering_van_city, true)
	if aud and caterer_leaves:
		aud.stream = caterer_leaves
		aud.play()
	_hurry_up_timer = null

func _set_van_visible(van_parts: Array[Node3D], visible: bool) -> void:
	for part in van_parts:
		if part:
			part.visible = visible
			# Toggle collision shape if present (assumes a child named "CollisionShape3D")
			var collision := part.get_node_or_null("CollisionShape3D")
			if collision:
				collision.disabled = not visible
