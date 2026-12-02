class_name GameEventResponseButtonUse
extends GameEventResponse

static var stack_overflow_check: bool = false
static var stack_overflow_count: int = 0
const MAX_STACK: int = 10

@export var targets: Array = []

func invoke(owner: Node) -> void:
	var is_root_invoker: bool = false
	if not stack_overflow_check:
		stack_overflow_check = true
		stack_overflow_count = 0
		is_root_invoker = true
	stack_overflow_count += 1
	if stack_overflow_count > MAX_STACK:
		stack_overflow_count = 0
		stack_overflow_check = false
		return
	super.invoke(owner)
	for target in targets:
		target.use()
	if is_root_invoker:
		stack_overflow_check = false
		stack_overflow_count = 0
