## Port of JiggleRigFixedUpdateHandler.cs (+ its JiggleRigHandler<T> base).
##
## Drives every registered JiggleRigBuilder from _physics_process.
## C# shares state through the generic JiggleRigHandler<T> (one static
## registry per closed generic type); GDScript has no generics, so each
## handler subclass carries its own static registry — equivalent to the
## per-type statics of JiggleRigHandler.cs:7-86.
##
## GDScript has no exceptions, so the C# try/catch that quarantines a
## throwing rig (JiggleRigFixedUpdateHandler.cs:17-22) becomes an
## is_instance_valid() filter: freed builders are marked invalid and
## committed for removal each tick.
##
## The Unity CachedSphereCollider enable/disable dance
## (JiggleRigFixedUpdateHandler.cs:8-9,24) is dropped — the port resolves
## jiggle radii analytically and never needs a physics-scene sphere.

class_name JiggleRigFixedUpdateHandler
extends Node

static var _instance: Node = null
static var _advancables: Array = []
static var _invalid_advancables: Dictionary = {}

## JiggleRigHandler.cs:54-59 AddJiggleRigAdvancable.
static func add_jiggle_rig_advancable(advancable: Object) -> void:
	_create_instance_if_needed()
	if _advancables.has(advancable):
		return
	_advancables.append(advancable)

## JiggleRigHandler.cs:62-69 RemoveJiggleRigAdvancable.
static func remove_jiggle_rig_advancable(advancable: Object) -> void:
	if _advancables.has(advancable):
		_advancables.erase(advancable)
	_remove_instance_if_needed()

## JiggleRigHandler.cs:20-22 — stand-in for the C# catch block.
static func mark_advancable_invalid(advancable: Object) -> void:
	_invalid_advancables[advancable] = true

## JiggleRigHandler.cs:24-39 CreateInstanceIfNeeded.
static func _create_instance_if_needed() -> void:
	if _instance != null and is_instance_valid(_instance):
		return
	var handler: JiggleRigFixedUpdateHandler = JiggleRigFixedUpdateHandler.new()
	handler.name = "JiggleRigFixedUpdateHandler"
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child.call_deferred(handler)
		_instance = handler
	else:
		_instance = handler

## JiggleRigHandler.cs:41-52 RemoveInstanceIfNeeded.
static func _remove_instance_if_needed() -> void:
	if not _advancables.is_empty():
		return
	if _instance == null:
		return
	if is_instance_valid(_instance):
		_instance.queue_free()
	_instance = null

func _enter_tree() -> void:
	# JiggleRigHandler.cs:77-85 OnEnable — one instance only.
	if _instance != null and _instance != self and is_instance_valid(_instance):
		queue_free()
		return
	_instance = self
	set_physics_process(true)

func _exit_tree() -> void:
	if _instance == self:
		_instance = null

## JiggleRigFixedUpdateHandler.cs:7-27 FixedUpdate.
func _physics_process(delta: float) -> void:
	_advance_all(delta)

func _advance_all(delta: float) -> void:
	var gravity := JiggleDefaults.get_default_gravity()
	var time := JiggleBone._get_time()
	var time_one_back := time - JiggleBone.VERLET_TIME_STEP
	for advancable in _advancables:
		if not is_instance_valid(advancable):
			# Freed rig: the C# version catches the thrown exception and
			# quarantines it (cs:19-21); GDScript can't catch, so drop it.
			mark_advancable_invalid(advancable)
			continue
		if advancable.get("enabled") == false:
			continue
		advancable.advance(delta, gravity, time, time_one_back, null)
	_commit_removal_of_invalid_advancables()

## JiggleRigHandler.cs:13-18 CommitRemovalOfInvalidAdvancables.
func _commit_removal_of_invalid_advancables() -> void:
	if _invalid_advancables.is_empty():
		return
	for i in range(_advancables.size() - 1, -1, -1):
		if _invalid_advancables.has(_advancables[i]):
			_advancables.remove_at(i)
	_invalid_advancables.clear()
