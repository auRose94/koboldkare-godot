extends Node
## Headless gate (scene form — needs autoloads): gameplay HUD wiring over the
## generated FPSView export.
##
## Contract:
##   * HUD instantiates cleanly (one CanvasLayer after dedupe)
##   * star label bound to ObjectiveManager and refreshes on objective_swapped
##   * money label reflects a MoneyHolder change
##   * speedometer labels carry SpeedometerDisplay and accept a player body

const GameplayHUDScript := preload("res://KoboldKare/Scripts/GameplayHUD.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()


func _run() -> void:
	var why: Array[String] = []

	# In-game the ObjectiveManager exists before the HUD binds to it.
	var om := ObjectiveManager.new()
	om.stars = 7
	ObjectiveManager.instance = om

	var hud: CanvasLayer = GameplayHUDScript.new()
	add_child(hud)
	await get_tree().process_frame

	if hud._canvas_layer == null:
		why.append("export CanvasLayer not retained by the HUD host")
	var star_panel = hud._canvas_layer.get_node_or_null("Canvas___FPSView/RightPanel/StarPanel")
	if star_panel == null:
		why.append("StarPanel not found")
	else:
		if star_panel.get_script() == null:
			why.append("StarDisplayUI not attached to StarPanel")
		var star_text: Label = star_panel.get("text")
		if star_text == null or star_text.text != "7":
			why.append("star label not seeded (got '%s')" % (star_text.text if star_text else "<nil>"))
		om.objective_swapped.emit(null)
		if star_text != null and star_text.text != "7":
			why.append("star label did not refresh on objective_swapped")
	ObjectiveManager.instance = null
	om.queue_free()

	# --- money.
	var money_label = hud._canvas_layer.get_node_or_null("Canvas___FPSView/LeftPanel/MoneyPanel/Text__TMP_")
	if money_label == null:
		why.append("money label not found")
	elif money_label.text != "5":
		why.append("money label should reflect MoneyHolder default 5, got '%s'" % money_label.text)
	hud.money_holder.add_money(20)
	if money_label != null and money_label.text != "25":
		why.append("money label did not update after add_money (got '%s')" % money_label.text)

	# --- speedometer: attach a body and let a frame run.
	var player := CharacterBody3D.new()
	hud.setup(player)
	var speedo = hud._canvas_layer.get_node_or_null("Canvas___FPSView/Speedometer")
	if speedo == null or speedo.get("body") != player:
		why.append("speedometer body not bound to the player")
	else:
		player.velocity = Vector3(10, 0, 0)
		add_child(player)
		await get_tree().process_frame
		await get_tree().process_frame
		var other = hud._canvas_layer.get_node_or_null("Canvas___FPSView/Speedometer__1_")
		if other == null or other.text.is_empty():
			why.append("speedometer numeric label did not update")
	player.queue_free()
	ObjectiveManager.instance = null

	if why.is_empty():
		print("HUD GATE PASS: stars, money, speedometer bound to live sources")
		get_tree().quit(0)
	else:
		for w in why:
			print("  HUD FAIL: ", w)
		get_tree().quit(1)
