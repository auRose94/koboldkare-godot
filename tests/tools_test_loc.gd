extends SceneTree
## Headless smoke test for the Loc autoload. Run:
##   godot --headless --path . --script res://tests/tools_test_loc.gd

var _checked := false

func _init() -> void:
	process_frame.connect(_on_frame)

func _on_frame() -> void:
	if _checked:
		return
	_checked = true
	var loc := root.get_node_or_null("Loc")
	if loc == null:
		print("FAIL: Loc autoload not present in root")
		quit(1)
		return
	var fail := 0
	fail += _check("EN PLAY", loc.text("PLAY"), "Play")
	fail += _check("EN OPTIONS", loc.text("OPTIONS"), "Options")
	fail += _check("EN tex-a", loc.texture("<Keyboard>/a"), "res://models/textures/A_Key_Light.png")

	TranslationServer.set_locale("es")
	fail += _check("ES PLAY", loc.text("PLAY"), "Jugar")
	fail += _check("ES QUIT", loc.text("QUIT"), "Salir")

	TranslationServer.set_locale("ja")
	fail += _check("JA PLAY", loc.text("PLAY"), "遊ぶ")
	TranslationServer.set_locale("de")
	fail += _check("DE QUIT", loc.text("QUIT"), "Beenden")

	# missing key falls back to the key itself
	fail += _check("MISSING", loc.text("NO_SUCH_KEY_XYZ"), "NO_SUCH_KEY_XYZ")

	print("locales (%d): %s" % [loc.locales().size(), ", ".join(loc.locales())])
	print("string keys: %d  texture keys: %d" % [loc.keys().size(), loc.texture_keys().size()])
	if fail == 0:
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % fail)
	quit(1 if fail else 0)

func _check(label: String, got: String, want: String) -> int:
	var ok := got == want
	if ok:
		print("PASS  %s = %s" % [label, got])
	else:
		print("FAIL  %s: got=%s want=%s" % [label, got, want])
	return 0 if ok else 1
