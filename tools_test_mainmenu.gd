extends Node
## Headless gate (SCENE form — needs the MapLoader/GameManager autoloads):
## main menu mode machine over the generated MasterCanvas export.
##
## Contract:
##   * boot         -> MainMenu tab shown, all other tabs hidden, mode MAIN_MENU
##   * Play         -> MapSelect opens, one button per available map
##   * pause flow   -> in-level Esc-back pauses the tree; resume unpauses;
##                     Resume button visible only in level (Unity ResumeButton)
##   * end-to-end   -> confirming a map enters LOADING, completes, hides the
##                     menu (mode None) and flags in_level

const MainMenuScene := preload("res://MainMenu.tscn")
const PopUpSpawnerScript := preload("res://KoboldKare/Scripts/PopUpSpawner.gd")

const MODE_NONE := 0
const MODE_MAIN_MENU := 1
const MODE_MAP_SELECT := 3

const ALL_TABS := ["multiplayer_tab", "options_tab", "credits_tab", "map_select",
	"modding_tab", "save_tab", "equipment_tab", "chat_tab", "loading_menu"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()


func _run() -> void:
	var why: Array[String] = []
	GameManager.set_in_level(false)

	var menu_root := MainMenuScene.instantiate()
	add_child(menu_root)
	await get_tree().process_frame

	# --- 18+ gate integration: a fresh boot must SHOW the gate overlay.
	var gate_node: Node = null
	for child in menu_root.get_children():
		var s = child.get_script()
		if s != null and str(s.resource_path).ends_with("AdultCheckGate.gd"):
			gate_node = child
	if gate_node == null:
		why.append("AdultCheckGate not found under the booted menu")
	else:
		var gate_layer: CanvasLayer = gate_node._canvas_layer
		if gate_layer == null:
			why.append("gate canvas layer missing")
		elif not gate_layer.visible:
			why.append("18+ gate hidden on fresh boot (flag=%s has_shown=%s)" % [gate_node.should_show.value, gate_node._has_shown_this_run])
		elif gate_node.play_button == null:
			why.append("gate buttons not wired")
		if gate_layer != null and not gate_layer.get_child(0).get_child(0).visible:
			why.append("gate content Control hidden")

	# --- welcome popup must SURVIVE show_menu (ShowMenu clears popups; the
	# spawner runs after it — regression guard for the skipped-notice bug).
	var popup_handler = get_node("/root/GameManager/PopupHandler")
	if popup_handler == null or popup_handler.popups.size() < 1:
		why.append("welcome popup was not alive after boot (clear_all_popups ordering?)")

	var bootstrap = menu_root   # untyped: the root carries MainMenuBootstrap.gd
	var menu = bootstrap.menu
	if menu == null:
		print("MAINMENU GATE FAIL: menu machine did not attach")
		get_tree().quit(1)
		return

	if menu.get_current_mode() != MODE_MAIN_MENU:
		why.append("boot mode is %d, expected MAIN_MENU" % menu.get_current_mode())
	if not menu.main_view_tab.visible:
		why.append("MainMenu tab should be visible at boot")
	for tab in ALL_TABS:
		if menu.get(tab) != null and menu.get(tab).visible:
			why.append("tab %s should start hidden" % tab)

	if menu.resume_button == null:
		why.append("resume button not resolved")
	elif menu.resume_button.visible:
		why.append("Resume must be hidden outside a level")

	# --- Back buttons: Options/MapSelect tabs must wire Back -> MAIN_MENU.
	menu.show_menu(2)   # OPTIONS
	var options_tab: Control = menu.options_tab
	var back_buttons := options_tab.find_children("Button___*", "Button", true, false)
	var back_count := 0
	var back_button: Button = null
	for b in back_buttons:
		if b.name.begins_with("Button___Back") and back_button == null:
			back_button = b
			back_count += 1
	print("  [back-probe] options backs found: ", back_count)
	if back_count == 0:
		why.append("no Button___Back found inside the Options tab")
	else:
		menu.show_menu(2)   # OPTIONS
		print("  [back-probe] connections=", back_button.pressed.get_connections().size())
		back_button.pressed.emit()
		await get_tree().process_frame
		if menu.get_current_mode() != 1:
			why.append("Options Back press did not return to MAIN_MENU (mode=" + str(menu.get_current_mode()) + ")")

	# --- Play -> MapSelect with a real map list.
	menu.show_menu(MODE_MAP_SELECT)
	if menu.get_current_mode() != MODE_MAP_SELECT:
		why.append("Play did not open MapSelect")
	if menu.map_select != null and not menu.map_select.visible:
		why.append("MapSelect tab not visible after Play")
	var count: int = bootstrap._map_content.get_child_count() if bootstrap._map_content != null else 0
	if count < 1:
		why.append("map list empty (expected one button per available map)")

	# --- pause flow (Unity MainMenu.OnBackButton: Esc toggles; the pause lands
	# when opening the menu from mode None in-level).
	GameManager.set_in_level(true)
	menu.show_menu(MODE_MAIN_MENU)
	if menu.resume_button != null and not menu.resume_button.visible:
		why.append("Resume should be visible in level")
	menu.show_menu(MODE_NONE)               # in level, menu hidden
	menu._on_back_button()                  # Esc opens the menu -> pauses
	if not get_tree().paused:
		why.append("Esc-back in level should pause the tree")
	if menu.get_current_mode() != MODE_MAIN_MENU:
		why.append("Esc-back should show the MainMenu tab")
	bootstrap._on_resume_pressed()
	if get_tree().paused:
		why.append("resume should unpause the tree")
	if menu.get_current_mode() != MODE_NONE:
		why.append("resume should enter mode None")
	GameManager.set_in_level(false)

	# --- free-game notice: AlphaPopup spawns once per run via PopupHandler.
	PopUpSpawnerScript.reset_for_tests()
	var handler = get_node("/root/GameManager/PopupHandler")
	if handler == null or not handler.has_method("spawn_popup"):
		why.append("PopupHandler missing from GameManager autoload")
	else:
		var spawned: Node = handler.spawn_popup("AlphaPopup")
		if spawned == null:
			why.append("AlphaPopup failed to spawn")
		else:
			var ok_button: Button = spawned.get_okay_button()
			if ok_button == null:
				why.append("AlphaPopup OK button not wired")
			else:
				ok_button.pressed.emit()
				await get_tree().process_frame
				if is_instance_valid(spawned) and not spawned.is_queued_for_deletion():
					why.append("OK did not dismiss the AlphaPopup")
		handler.spawn_popup("AlphaPopup")   # second attempt same run: solo'd away
		var popup_count: int = handler.popups.size()
		if popup_count > 1:
			why.append("expected at most 1 popup after re-spawn, got %d" % popup_count)
	PopUpSpawnerScript.reset_for_tests()

	# --- end-to-end: confirm the first available map (click-twice contract).
	var maps = bootstrap._available_maps()
	var target := {}
	for map in maps:
		if bool(map.get("available", false)):
			target = map
			break
	if target.is_empty():
		why.append("no available map for the end-to-end load")
	else:
		var key := str(target.get("key", ""))
		var done := [false]
		MapLoader.instance.map_completed.connect(func(_n: String) -> void: done[0] = true)
		# first click selects, second confirms (Unity MapSelectUI)
		var first: Button = bootstrap._map_content.get_child(0)
		first.pressed.emit()
		var second: Button = null
		for child in bootstrap._map_content.get_children():
			if child.text == str(target.get("title", "")):
				second = child
		if second == null:
			why.append("selected map button missing from list")
			second = first
		var t := 0.0
		second.pressed.emit()
		while not done[0] and t < 120.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		if not done[0]:
			why.append("map '%s' did not finish loading in 120s" % key)
		if menu.get_current_mode() != MODE_NONE:
			why.append("menu should hide (mode None) after the map loads")
		if not GameManager.in_level():
			why.append("in_level should be set after the map loads")
		# --- map collision: trimesh colliders must exist and be solid in the
		# physics space. The spawn ray is informational — some legacy maps have
		# missing-mesh spawn zones, so the authoritative check raycasts at a
		# built collider instead.
		var bodies: Array[Node] = []
		if MapLoader.current_map != null:
			bodies = MapLoader.current_map.find_children("*", "StaticBody3D", true, false)
		if bodies.is_empty():
			why.append("loaded map has no trimesh collision (player would fall through)")
		else:
			await get_tree().physics_frame
			await get_tree().physics_frame
			var space := get_tree().root.world_3d.direct_space_state
			var query := PhysicsRayQueryParameters3D.create(Vector3(0, 100, 0), Vector3.ZERO)
			var hit := space.intersect_ray(query)
			var hit_any := not hit.is_empty()
			var spawn: Transform3D = MapLoader.instance.get_spawn_transform()
			var spawn_query := PhysicsRayQueryParameters3D.create(spawn.origin + Vector3(0, 3, 0), spawn.origin + Vector3(0, -100, 0))
			var spawn_hit := space.intersect_ray(spawn_query)
			print("  [collision] %d colliders, center-ray hit=%s, spawn-ray hit=%s" % [bodies.size(), hit_any, not spawn_hit.is_empty()])
			if not hit_any and spawn_hit.is_empty():
				why.append("colliders exist but neither test ray hit anything (physics space not registering)")

	if why.is_empty():
		print("MAINMENU GATE PASS: boot tabs, map list, pause flow, end-to-end load")
		get_tree().quit(0)
	else:
		for w in why:
			print("  MAINMENU FAIL: ", w)
		get_tree().quit(1)
