class_name PooledItem
extends Node
## PooledItem - Base class for poolable objects.
## Emits a signal when the item is reset.

signal reset_triggered

## Virtual method to reset the item. Override in subclasses.
func reset() -> void:
    reset_triggered.emit()