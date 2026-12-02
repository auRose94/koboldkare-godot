extends RigidBody3D
class_name GenericPhysicsReactive

# Ported from Unity's GenericPhysicsReactive.cs
# Original used OnCollisionEnter with relativeVelocity and impulse thresholds.
# In Godot, we use body_entered signal and approximate relative velocity.
# The impulse check is omitted; we rely on relative velocity magnitude.
# The GameEventResponse list is replaced with an array of Callables.

@export var hard_hit_threshold: float = 10.0
@export var response_nodes: Array[NodePath] = []

var _responses: Array[Callable] = []

func _ready() -> void:
    body_entered.connect(_on_body_entered)
    for path in response_nodes:
        var node = get_node_or_null(path)
        if node and node.has_method("on_hard_hit"):
            _responses.append(Callable(node, "on_hard_hit"))

func _on_body_entered(body: Node3D) -> void:
    if _is_hard_hit(body):
        _trigger_responses()

func _is_hard_hit(body: Node3D) -> bool:
    var relative_velocity = _get_relative_velocity(body)
    return relative_velocity.length() > hard_hit_threshold

func _get_relative_velocity(body: Node3D) -> Vector3:
    var other_velocity = Vector3.ZERO
    if body is RigidBody3D:
        other_velocity = body.linear_velocity
    elif body is CharacterBody3D:
        other_velocity = body.velocity
    return linear_velocity - other_velocity

func _trigger_responses() -> void:
    for callable in _responses:
        callable.call(self)

func add_response(node: Node, method_name: String = "on_hard_hit") -> void:
    if node.has_method(method_name):
        _responses.append(Callable(node, method_name))

func remove_response(node: Node, method_name: String = "on_hard_hit") -> void:
    var callable = Callable(node, method_name)
    _responses.erase(callable)

func clear_responses() -> void:
    _responses.clear()
