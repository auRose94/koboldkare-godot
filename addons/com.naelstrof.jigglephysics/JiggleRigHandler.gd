class_name JiggleRigHandler
extends Node

# Static singleton and registry
static var _instance: JiggleRigHandler = null
static var _jiggle_rigs: Array = []
static var _invalid_advancables: Dictionary = {}

## Called when the node enters the scene tree for the first time.
func _enter_tree() -> void:
    # Ensure only one instance exists
    if _instance != null and _instance != self:
        queue_free()
        return
    _instance = self
    set_process(true)

func _exit_tree() -> void:
    if _instance == self:
        _instance = null

func _process(_delta: float) -> void:
    _commit_removal_of_invalid_advancables()

## Creates the singleton instance if it doesn't exist.
static func _create_instance_if_needed() -> void:
    if _instance != null:
        return

    # Initialize static lists if they were cleared
    if _jiggle_rigs == null:
        _jiggle_rigs = []
    if _invalid_advancables == null:
        _invalid_advancables = {}

    var handler: JiggleRigHandler = JiggleRigHandler.new()
    handler.name = "JiggleRigHandler"
    var tree := Engine.get_main_loop() as SceneTree
    if tree:
        tree.root.add_child(handler)
        # Set as process always to keep it alive
        handler.set_process(true)
    else:
        # Fallback: just keep reference
        _instance = handler

## Removes the singleton instance if no rigs remain.
static func _remove_instance_if_needed() -> void:
    if _jiggle_rigs.size() != 0:
        return
    if _instance == null:
        return
    _jiggle_rigs = []
    _invalid_advancables = {}
    _instance.queue_free()
    _instance = null

## Adds an advancable to the tracked list.
static func add_jiggle_rig_advancable(advancable: Object) -> void:
    _create_instance_if_needed()
    if _jiggle_rigs.has(advancable):
        return
    _jiggle_rigs.append(advancable)

## Removes an advancable from the tracked list.
static func remove_jiggle_rig_advancable(advancable: Object) -> void:
    if _jiggle_rigs.has(advancable):
        _jiggle_rigs.erase(advancable)
        _remove_instance_if_needed()
    else:
        _remove_instance_if_needed()

## Marks an advancable as invalid for later removal.
static func mark_advancable_invalid(advancable: Object) -> void:
    _invalid_advancables[advancable] = true

## Removes all invalid advancables from the list.
func _commit_removal_of_invalid_advancables() -> void:
    if _invalid_advancables.size() == 0:
        return
    for i in range(_jiggle_rigs.size() - 1, -1, -1):
        var rig = _jiggle_rigs[i]
        if _invalid_advancables.has(rig):
            _jiggle_rigs.remove_at(i)
    _invalid_advancables.clear()