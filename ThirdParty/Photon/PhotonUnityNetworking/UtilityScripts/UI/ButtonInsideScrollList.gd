extends Button

var scroll_container: ScrollContainer

func _ready():
	scroll_container = _find_parent_scroll_container()
	if scroll_container:
		button_down.connect(_on_button_down)
		button_up.connect(_on_button_up)

func _find_parent_scroll_container() -> ScrollContainer:
	var node = get_parent()
	while node:
		if node is ScrollContainer:
			return node
		node = node.get_parent()
	return null

func _on_button_down():
	if scroll_container:
		scroll_container.scroll_active = false

func _on_button_up():
	if scroll_container:
		scroll_container.scroll_active = true