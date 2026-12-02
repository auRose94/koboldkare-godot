extends Node
# Smoke test for the KodotKareNative GDExtension bridge (KodotKareExtension/).
# Run: ./godot --headless --path . res://tests/tools_test_native.tscn

func _ready() -> void:
	var failures := 0
	var node := KodotKareNative.new()
	add_child(node)
	if node.bridge_version() == "":
		print("FAIL bridge_version empty")
		failures += 1
	else:
		print("PASS  bridge_version=", node.bridge_version())
	var s := node.sum(2.0, 3.0)
	if absf(s - 5.0) > 0.0001:
		print("FAIL  sum(2,3)=", s)
		failures += 1
	else:
		print("PASS  sum(2.0, 3.0) = ", s)
	node.queue_free()
	if failures > 0:
		print("NATIVE_TEST FAILED (", failures, " failures)")
		get_tree().quit(1)
	else:
		print("NATIVE_TEST PASS")
		get_tree().quit(0)
