extends Node
class_name Screenshotter

func get_screenshot(callable: Callable = Callable()) -> PackedByteArray:
	return PackedByteArray()

func take_screenshot() -> Image:
	var viewport := get_viewport()
	if viewport != null:
		return viewport.get_texture().get_image()
	return Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
