extends SceneTree
## Headless gate: 18+ adult-check boot gate (AdultCheckGate port).
##
## Contract under test:
##   * fresh run        -> canvas shown once, ShouldShowWarning consumed to 0
##   * Play click       -> overlay dismissed, gate_passed emitted
##   * second same-run  -> starts hidden (ShowOnceUI static semantics)
##   * wiring           -> ButtonMouseOver on both buttons, QuitFrom18Check on
##                         Back, StealFocus child on Play, duplicate exported
##                         CanvasLayer dropped (UiExporter duplication debt)
##
## _ready only fires once the main loop runs a frame, so the test awaits
## process_frame after adding nodes (SceneTree --script gates have no autoloads).

const GateScript := preload("res://KoboldKare/Scripts/AdultCheckGate.gd")
const MouseOverScript := preload("res://KoboldKare/Scripts/ButtonMouseOver.gd")
const QuitScript := preload("res://KoboldKare/Scripts/Utility/QuitFrom18Check.gd")
const ShouldShow := preload("res://resources/scriptableobjects/should_show_warning.tres")


func _init() -> void:
	_run()


func _run() -> void:
	var why: Array[String] = []
	GateScript.reset_for_tests()

	# --- fresh run: reset the shared flag to its on-disk starting value (Unity
	# ScriptableFloat.OnEnable resets it to startingValue at every app launch).
	var flag = ShouldShow
	flag.set_without_notify(1.0)

	var passed_signal := [false]
	var gate = GateScript.new()
	gate.gate_passed.connect(func() -> void: passed_signal[0] = true)
	root.add_child(gate)
	await process_frame
	await process_frame

	if gate._canvas_root == null:
		why.append("gate canvas root missing")
	if gate._canvas_layer != null and not gate._canvas_layer.visible:
		why.append("fresh run: canvas should be visible")
	if not is_equal_approx(flag.value, 0.0):
		why.append("ShouldShowWarning should be consumed to 0, got %s" % flag.value)

	var play: Button = gate.play_button
	var back: Button = gate.back_button
	if play == null or back == null:
		why.append("Play/Back buttons not found in exported canvas")
	else:
		if play.get_script() != MouseOverScript:
			why.append("ButtonMouseOver not attached to Play")
		if back.get_script() != MouseOverScript:
			why.append("ButtonMouseOver not attached to Back")
		if play.get_node_or_null("StealFocus") == null:
			why.append("StealFocus child missing on Play")
		var quit_node: Node = null
		for child in back.get_children():
			if child.get_script() == QuitScript:
				quit_node = child
		if quit_node == null:
			why.append("QuitFrom18Check not attached to Back")

	# Duplicate exported CanvasLayer must be dropped (exactly one remains).
	var layers := 0
	if gate._canvas_root != null:
		for child in gate._canvas_root.get_children():
			if child is CanvasLayer:
				layers += 1
	if layers != 1:
		why.append("expected exactly 1 CanvasLayer after dedupe, found %d" % layers)

	# --- Play click: dismiss + signal. (Guarded: a nil button already failed a
	# check above; emitting on nil would abort this function and hang the gate.)
	if play != null:
		play.pressed.emit()
	if gate._canvas_layer != null and gate._canvas_layer.visible:
		why.append("Play click did not dismiss the overlay")
	if not passed_signal[0]:
		why.append("gate_passed signal not emitted on Play")

	# --- second gate in the same run: starts hidden.
	var gate2 = GateScript.new()
	root.add_child(gate2)
	await process_frame
	if gate2._canvas_layer != null and gate2._canvas_layer.visible:
		why.append("second gate in same run should start hidden")

	if why.is_empty():
		print("ADULTCHECK GATE PASS: shown once per run, Play dismisses, wiring faithful")
		quit(0)
	else:
		for w in why:
			print("  ADULTCHECK FAIL: ", w)
		quit(1)
