class_name SlotMachineRow
extends Node3D

@export var strip: Node3D
@export var my_machine: Node
@export var tick_noise: AudioStream
@export var slot_locked: AudioStream

var time_interval: float
var row_stopped: bool = true
var stopped_slot: String = ""

var my_aud: AudioStreamPlayer3D

const strip_length: float = 30.625
const movement_length: float = 0.64
const slot_offset: float = 0.0
var random_val: float = 0.0


func _ready():
	row_stopped = true
	if my_machine:
		my_machine.handle_pulled.connect(_start_rotating)
	my_aud = get_node("AudioStreamPlayer3D")  # Assume an AudioStreamPlayer3D child


func _exit_tree():
	if my_machine:
		my_machine.handle_pulled.disconnect(_start_rotating)


func _start_rotating():
	stopped_slot = ""
	_rotate()


func _click():
	if my_aud and tick_noise:
		my_aud.stream = tick_noise
		my_aud.play()


func _clunk():
	if my_aud and slot_locked:
		my_aud.stream = slot_locked
		my_aud.play()


func _rotate():
	# Y Distance between Slots - 2.5
	# Divide into 4 -> 0.625f --> !! Corrected to 0.64 with a -0.1f offset for more accurate midlines !!
	#====Example Diagram demonstrating 6 rounds of Movement versus Valid Position====
	#CUP           > START < 
	#EMPTY         V
	#EMPTY         V
	#EMPTY         V
	#EMPTY         V
	#SILVER COIN   V
	#EMPTY         > STOP <  --> RETURNS EMPTY, NOT SILVER COIN

	#FROM ORIGIN POINT OF Y [0]
	# 49 STEPS UP          |   -15.3125f
	# 49 STEPS DOWN        |    15.3125f
	# TOTAL STRIP LENGTH   |   30.625f

	row_stopped = false
	time_interval = 0.025

	# Reseed for true randomness (Godot auto seeds, but we can force if needed)
	randomize()
	random_val = movement_length * roundi(randf_range(80, 114))

	for i in range(int(random_val)):
		if strip.position.y <= -(strip_length / 2.0):
			strip.position = Vector3(0, strip_length / 2.0, 0)

		strip.position = Vector3(0, slot_offset + (strip.position.y - movement_length), 0)

		if i > roundi(random_val * 0.5):
			time_interval = 0.05
		if i > roundi(random_val * 0.7):
			time_interval = 0.08
		if i > roundi(random_val * 0.95):
			time_interval = 0.16
		if i > roundi(random_val * 0.98):
			time_interval = 0.24

		_click()
		await get_tree().create_timer(time_interval).timeout

	#ACTUAL LAYOUT (4 BETWEEN EACH POSITION [2.56])
	#VALUE     | Y POSITION
	#===========================
	#00 GB     | -15.3125 ** -15.40751
	#01 CUP    | -12.7525 ** -12.8475
	#02 SC     | -10.1925 ** -10.2875
	#03 HOARD  | -7.6325 ** -7.727501
	#04 GB     | -5.0725 ** -5.167502
	#05 BS     | -2.5125 ?? -2.6075
	#06 SC     | 0.0475 ** 0.04750
	#07 RING   | 2.6075 ** 2.512497
	#08 CUP    | 5.1675 ?? 5.0725
	#09 SCRL   | 7.7275 ** 7.632496 == -0.095 diff
	#10 TC     | 10.2875 ** 10.1925 == -0.095 diff
	#11 RING   | 12.8475 ** 12.7525 == 0.095 diff
	#12 GB     | 15.4075 ?? 15.3125

	var current_y_pos = strip.position.y
	stopped_slot = "Empty"

	if _float_compare(current_y_pos, -15.40751):
		stopped_slot = "Gold Bar"
	if _float_compare(current_y_pos, -12.8475):
		stopped_slot = "Cup"
	if _float_compare(current_y_pos, -10.2875):
		stopped_slot = "Silver Coin"
	if _float_compare(current_y_pos, -7.727501):
		stopped_slot = "Hoard"
	if _float_compare(current_y_pos, -5.167502):
		stopped_slot = "Gold Bar"
	if _float_compare(current_y_pos, -2.607502):
		stopped_slot = "Blue Stone"
	if _float_compare(current_y_pos, 0.04750):
		stopped_slot = "Silver Coin"
	if _float_compare(current_y_pos, 2.512497):
		stopped_slot = "Ring"
	if _float_compare(current_y_pos, 5.0725):
		stopped_slot = "Cup"
	if _float_compare(current_y_pos, 7.632496):
		stopped_slot = "Scroll"
	if _float_compare(current_y_pos, 10.1925):
		stopped_slot = "Treasure Chest"
	if _float_compare(current_y_pos, 12.7525):
		stopped_slot = "Ring"
	if _float_compare(current_y_pos, 15.3125):
		stopped_slot = "Gold Bar"

	row_stopped = true
	_clunk()

	if my_machine:
		my_machine.check_for_update()

	await get_tree().create_timer(1.0).timeout


func _float_compare(a: float, b: float) -> bool:
	return is_equal_approx(a, b)