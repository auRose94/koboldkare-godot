#  Copyright (c) 2018 Virgile Bello, Stanislav Denisov
#  Ported to Godot 4 GDScript for single-player use.
#  Simplified: no thread safety, no segment linked list.

class_name ConcurrentPool
# A simple object pool. Not thread-safe (Godot GDScript is single-threaded by default).

var _items: Array = []
var _factory: Callable

func _init(capacity: int = 0, factory: Callable = Callable()) -> void:
	_factory = factory
	if capacity > 0:
		_items.resize(capacity)

# Acquire an item from the pool, or create a new one if empty.
func acquire() -> Variant:
	if _items.size() > 0:
		return _items.pop_back()
	elif _factory.is_valid():
		return _factory.call()
	else:
		return null

# Release an item back into the pool.
func release(item: Variant) -> void:
	_items.append(item)

# Returns the number of items currently in the pool.
func get_pool_size() -> int:
	return _items.size()