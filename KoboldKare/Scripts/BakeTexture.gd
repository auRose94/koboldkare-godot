@tool
extends Node
class_name BakeTexture

@export var result_texture: ImageTexture
@export var texture: Texture2D

func bake() -> void:
	if texture == null or result_texture == null:
		return
	var img: Image = texture.get_image()
	result_texture = ImageTexture.create_from_image(img)