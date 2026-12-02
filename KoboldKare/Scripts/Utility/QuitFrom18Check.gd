extends Node
## Port of Unity QuitFrom18Check: the 18Check Back button calls Quit(), which
## routes through GameManager.Quit() like the original. The GameManager autoload
## is looked up dynamically so this script also compiles in headless --script
## gates (no autoloads there — same constraint as the class_name note in
## GameManager.gd).

func quit() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("quit_game"):
		gm.quit_game()
	else:
		get_tree().quit()
