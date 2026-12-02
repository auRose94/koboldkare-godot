extends RefCounted
class_name Memory

# Simplified copy method for PackedByteArray.
# The original unsafe pointer-based methods are omitted because Godot doesn't support raw pointers.
static func copy(source: PackedByteArray, source_offset: int, destination: PackedByteArray, destination_offset: int, length: int) -> void:
	if length > 0:
		for i in range(length):
			destination[destination_offset + i] = source[source_offset + i]