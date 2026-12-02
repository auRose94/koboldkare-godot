extends Node
class_name GenericPool
## A simple object pool for Godot 4.
## Usage: Attach this to a node, set `prefab` to a PackedScene and `pool_size`.
## The prefab must have a signal `reset_triggered` that is emitted when the item is done.
## Call `try_instantiate()` to get an active instance, and `static_try_instantiate()` for static access.

var prefab: PackedScene
var pool_size: int = 10
var prefab_set: Array = []  # queue of inactive instances
var all_prefabs: Array = []
static var instance: GenericPool = null

func _ready() -> void:
    if prefab == null:
        push_error("GenericPool: prefab not set")
        return
    prefab_set = []
    all_prefabs = []
    instance = self
    for i in range(pool_size):
        all_prefabs.append(prepare_item())

func _exit_tree() -> void:
    if instance == self:
        instance = null

func prepare_item() -> Node:
    var thing: Node = prefab.instantiate()
    add_child(thing)
    # Connect the reset_triggered signal to enqueue the item back
    if thing.has_signal("reset_triggered"):
        thing.reset_triggered.connect(_on_reset_triggered.bind(thing))
    else:
        push_warning("Pooled item does not have a 'reset_triggered' signal")
    # Call reset if available
    if thing.has_method("reset"):
        thing.reset()
    thing.visible = false
    return thing

func _on_reset_triggered(item: Node) -> void:
    item.visible = false
    prefab_set.push_back(item)

func try_instantiate() -> Node:
    if prefab_set.size() > 0:
        var thing: Node = prefab_set.pop_front()
        thing.visible = true
        return thing
    return null

static func static_try_instantiate() -> Node:
    if instance != null and instance.prefab_set.size() > 0:
        var thing: Node = instance.prefab_set.pop_front()
        thing.visible = true
        return thing
    return null

static func get_pool_size() -> int:
    if instance != null:
        return instance.pool_size
    return 0