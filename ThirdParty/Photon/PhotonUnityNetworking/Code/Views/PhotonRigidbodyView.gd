class_name PhotonRigidbodyView
extends RigidBody3D

# Configuration flags
var m_synchronize_velocity: bool = true
var m_synchronize_angular_velocity: bool = false
var m_teleport_enabled: bool = false
var m_teleport_if_distance_greater_than: float = 3.0

# Save the rigidbody state into a dictionary
func save(node: Dictionary) -> void:
	node["position.x"] = position.x
	node["position.y"] = position.y
	node["position.z"] = position.z
	node["rotation.x"] = quaternion.x
	node["rotation.y"] = quaternion.y
	node["rotation.z"] = quaternion.z
	node["rotation.w"] = quaternion.w
	
	if m_synchronize_velocity:
		node["velocity.x"] = linear_velocity.x
		node["velocity.y"] = linear_velocity.y
		node["velocity.z"] = linear_velocity.z
		
	if m_synchronize_angular_velocity:
		node["angularVelocity.x"] = angular_velocity.x
		node["angularVelocity.y"] = angular_velocity.y
		node["angularVelocity.z"] = angular_velocity.z

# Load the rigidbody state from a dictionary
func load(node: Dictionary) -> void:
	var posx: float = node.get("position.x", 0.0)
	var posy: float = node.get("position.y", 0.0)
	var posz: float = node.get("position.z", 0.0)
	position = Vector3(posx, posy, posz)
	
	var rotx: float = node.get("rotation.x", 0.0)
	var roty: float = node.get("rotation.y", 0.0)
	var rotz: float = node.get("rotation.z", 0.0)
	var rotw: float = node.get("rotation.w", 1.0)
	quaternion = Quaternion(rotx, roty, rotz, rotw)
	
	if m_synchronize_velocity:
		var velx: float = node.get("velocity.x", 0.0)
		var vely: float = node.get("velocity.y", 0.0)
		var velz: float = node.get("velocity.z", 0.0)
		linear_velocity = Vector3(velx, vely, velz)
		
	if m_synchronize_angular_velocity:
		var vangx: float = node.get("angularVelocity.x", 0.0)
		var vangy: float = node.get("angularVelocity.y", 0.0)
		var vangz: float = node.get("angularVelocity.z", 0.0)
		angular_velocity = Vector3(vangx, vangy, vangz)