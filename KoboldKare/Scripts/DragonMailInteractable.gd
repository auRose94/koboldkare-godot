extends GenericUsable

# Audio source for interaction sounds
var src: AudioStreamPlayer
# Canvas layer for UI (if needed)
var tgt: CanvasLayer
# Reference to the mail handler
var dm_handler: DragonMailHandler
# Sprite displayed in UI
var display_sprite: Texture2D

func get_sprite(kobold: Node) -> Texture2D:
	return display_sprite

func use():
	# Pulling the screen up/down is entirely local, so no network broadcast needed.
	# In single-player, just call the base implementation and toggle the mail handler.
	super.use()
	dm_handler.toggle()
