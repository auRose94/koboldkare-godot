extends IGrabbable
class_name GrabbableProp
## Marks a physics prop (a RigidBody3D anywhere above this node) as grabbable
## by the Grabber, whose _find_grabbable walk looks for IGrabbable nodes and
## _find_body walks up from them to the RigidBody3D. MapLoader attaches one to
## doors and farm-plot rocks: the prop spawns FROZEN - it holds perfectly
## still (a door in its frame, a rock in its plot) until grabbed, then wakes
## into a throwable physics prop. (The hinge experiment was unstable in live
## maps and is retired; doors open by dragging the grabbed door aside.)

var body: RigidBody3D = null


func _ready() -> void:
	var node: Node = self
	while node != null:
		if node is RigidBody3D:
			body = node
			break
		node = node.get_parent()


func can_grab(_kobold: Node) -> bool:
	return true


## Grabbing wakes the frozen body - from here it is a throwable physics prop.
func on_grab_rpc(_kobold_id: int) -> void:
	if body != null:
		body.freeze = false


func on_release_rpc(_kobold_id: int, _velocity: Vector3) -> void:
	pass
