extends Node3D
class_name ISpoilable

## Interface for objects that can spoil.
## Any class that inherits from this must implement on_spoil().
## The transform property is inherited from Node3D.

func on_spoil():
	push_error("on_spoil() not implemented in " + name)
