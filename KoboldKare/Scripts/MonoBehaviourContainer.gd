class_name MonoBehaviourContainer
extends Node
## Generic container for Unity MonoBehaviour data that has no ported .gd yet.
##
## Emitted by the DB-driven scene reconstruction for every source MonoBehaviour:
## the original Unity class name + script GUID are preserved, and the FULL
## serialized field set is carried as a Dictionary of named Variants (Vectors,
## Colors, numbers, strings, nested dicts/lists, asset GUID refs). When the real
## script is ported later, this node can be replaced or read for its data.

@export var unity_class: String = ""
@export var unity_guid: String = ""
@export var fields: Dictionary = {}
