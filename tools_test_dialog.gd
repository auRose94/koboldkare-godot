extends Node
## Headless gate (scene form): DialogueStarter typewriter contract.
##
##   * star-gated line selection via ObjectiveManager (Unity GetStars)
##   * talk() typewrites the selected line, then clears and unsets talking
##   * null bubble/animator tolerated (port robustness)

const DialogueStarterScript := preload("res://KoboldKare/Scripts/DialogueStarter.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()


func _run() -> void:
	var why: Array[String] = []

	var om := ObjectiveManager.new()
	om.stars = 2
	ObjectiveManager.instance = om

	var starter: Node = DialogueStarterScript.new()
	var bubble := Control.new()
	var label := Label.new()
	starter.set("speech_background_bubble", bubble)
	starter.set("text_label", label)
	var infos: Array[Dictionary] = [
		{"minimum_star_count": 0, "dialogue": ["low star line"]},
		{"minimum_star_count": 2, "dialogue": ["a much longer high star line for the typewriter check"]},
	]
	starter.set("dialogue_infos", infos)
	add_child(starter)
	add_child(bubble)
	add_child(label)
	await get_tree().process_frame

	if starter.get_stars() != 2:
		why.append("get_stars should read ObjectiveManager, got %s" % starter.get_stars())

	bubble.visible = false
	starter.use()
	if not starter.talking:
		why.append("use() should start talking")
	await get_tree().create_timer(0.5).timeout
	if not bubble.visible:
		why.append("speech bubble should be visible while talking")
	var mid_text: String = label.text
	if mid_text != "a much longer high star line for the typewriter check":
		why.append("star-gated selection wrong, showing '%s'" % mid_text)

	# typewriter reveals characters progressively (line is 14 chars, 0.025s/char)
	if label.visible_characters <= 0 or label.visible_characters >= mid_text.length():
		why.append("typewriter should be mid-reveal, got %d/%d" % [label.visible_characters, mid_text.length()])

	# full line + 3s hold
	var t := 0.0
	while starter.talking and t < 20.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	if starter.talking:
		why.append("talk() did not finish within 20s")
	if bubble.visible:
		why.append("speech bubble should hide after talking")

	ObjectiveManager.instance = null
	om.queue_free()

	if why.is_empty():
		print("DIALOG GATE PASS: star gating, typewriter, bubble lifecycle")
		get_tree().quit(0)
	else:
		for w in why:
			print("  DIALOG FAIL: ", w)
		get_tree().quit(1)
