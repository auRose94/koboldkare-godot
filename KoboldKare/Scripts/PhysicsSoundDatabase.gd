extends Node

# This script is a data container for physics sounds used in the game engine's sound system, 
# mirroring the Unity component functionality.
class PhysicsSoundDatabase:
	@export var materials: Array[PhysicsAudioGroup] = []