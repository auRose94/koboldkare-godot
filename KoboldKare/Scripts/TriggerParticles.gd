## TriggerParticles (Triggered Particle System)

# This script manages particle spawns based on character location/state.
# These nodes must be attached to a parent Area3D or CharacterBody3D in the scene tree.

extends Node

@export var rightParticles: GPUParticles3D
@export var leftParticles: GPUParticles3D


func spawn_right_foot():
	get_node("rightParticles").emit(30)

func spawn_left_foot():
	get_node("leftParticles").emit(30)