extends RefCounted
class_name ArrayPoolEventSource

const LOG_ENABLED = true

enum BufferAllocatedReason { POOLED, OVER_MAXIMUM_SIZE, POOL_EXHAUSTED }

static func _format_message(module: String, message: String) -> String:
	var time_str = Time.get_time_string_from_system()
	return "[%s] [NetStack.%s] %s" % [time_str, module, message]

static func info(module: String, message: String) -> void:
	if LOG_ENABLED:
		print(_format_message(module, message))

static func warning(module: String, message: String) -> void:
	if LOG_ENABLED:
		push_warning(_format_message(module, message))

static func buffer_allocated(buffer_id: int, buffer_size: int, pool_id: int, bucket_id: int, reason: BufferAllocatedReason) -> void:
	if not LOG_ENABLED:
		return
	var reason_str = "Pooled" if reason == BufferAllocatedReason.POOLED else ("OverMaximumSize" if reason == BufferAllocatedReason.OVER_MAXIMUM_SIZE else "PoolExhausted")
	var message = "Buffer allocated (Buffer ID: %d, Buffer size: %d, Pool ID: %d, Bucket ID: %d, Reason: %s)" % [buffer_id, buffer_size, pool_id, bucket_id, reason_str]
	if reason == BufferAllocatedReason.POOLED:
		info("Buffers", message)
	else:
		warning("Buffers", message)

static func buffer_rented(buffer_id: int, buffer_size: int, pool_id: int, bucket_id: int) -> void:
	if not LOG_ENABLED:
		return
	var message = "Buffer rented (Buffer ID: %d, Buffer size: %d, Pool ID: %d, Bucket ID: %d)" % [buffer_id, buffer_size, pool_id, bucket_id]
	info("Buffers", message)

static func buffer_returned(buffer_id: int, buffer_size: int, pool_id: int) -> void:
	if not LOG_ENABLED:
		return
	var message = "Buffer returned (Buffer ID: %d, Buffer size: %d, Pool ID: %d)" % [buffer_id, buffer_size, pool_id]
	info("Buffers", message)