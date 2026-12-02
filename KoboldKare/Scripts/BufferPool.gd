extends Node
class_name BufferPool

static var instance: BufferPool = null

func _ready():
    if instance != null and instance != self:
        queue_free()
        return
    instance = self

static func serialize_bit_buffer(out_stream, custom_object) -> int:
    # Network serialization omitted for single-player Godot.
    return 0

static func deserialize_bit_buffer(in_stream, length: int) -> Object:
    # Network deserialization omitted for single-player Godot.
    return null