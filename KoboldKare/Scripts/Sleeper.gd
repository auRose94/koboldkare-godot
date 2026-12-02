## KoboldCare/Utility/GenericUsable/Sleeper.gd
# Ported and Reemed #

class Sleeper extends Node:

	@export var wake_up_scene: GameEventGeneric
	@export var sleep_scene: GameEventGeneric
	@export var sprite: Sprite2D

	func get_sprite(kobold: Kobold) -> Sprite2D:
		return self.sprite

	# Godot replaces Unity's Awake/StartCoroutine with built-in mechanisms or custom setups.
	# We will handle the coroutine logic inside a dedicated sleep function.
	func _ready() -> void:
		pass # Implementation moved to 'use' method

	# CanUse in MonoBehavior is replaced by Godot signals or methods like can_use(kobold)
	func can_use(kobold: Kobold) -> bool:
		return true

	# LocalUse (Photon stuff) removed entirely.
	# The functionality was tied to networking and needs a complete redesign for single player/Godot multiplayer setup.
	func local_use() -> void:
		pass # Removed Photon RPC call

	# Use in MonoBehavior is replaced by use() method, which handles Godot coroutines (await).
	func use() -> void:
		sleep_routine()


	## Sleeps Routine ##
	# Replaces Unity's IEnumerator/yield return new WaitForSeconds(0.5f); pattern with GDScript async await and sleep functions.
	func sleep_routine():
		await wake_up_scene.raise()

		# Godot doesn't have a built-in SleepRoutine, so we use the engine's await mechanism for time passing.
		await get_tree().create_deferred(Callable(self, "_sleep").bind()).timeout(0.5)
		await sleep_scene.raise()

	## Saves data ##
	# Replaces JSONNode writing/reading with Godot's native serialization mechanisms (e.g., save/load nodes).
	func _save(data: Dictionary) -> void:
		data["sprite_path"] = sprite.texture.resource_path

	func _load(data: Dictionary) -> void:
		pass # Placeholder for custom loading logic if needed