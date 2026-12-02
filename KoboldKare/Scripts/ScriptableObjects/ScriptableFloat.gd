class_name ScriptableFloat
extends Resource
## A scriptable float resource that holds a value with min/max clamping and signals.

signal on_exhaust(value: float)
signal on_full(value: float)
signal on_changed(value: float)

@export var starting_value: float = 0.0:
	set(v):
		starting_value = v
		# Unity ScriptableFloat.OnEnable(): value resets to startingValue when
		# the asset loads (i.e. every app run). Godot assigns .tres fields AFTER
		# _init(), so the load-time assignment is what must re-apply the state.
		_value = clampf(v, _min, _max)
		_last_value = _value
@export var starting_max: float = 100.0:
	set(v):
		starting_max = v
		_max = v
		_value = minf(_value, _max)
@export var starting_min: float = 0.0:
	set(v):
		starting_min = v
		_min = v
		_value = maxf(_value, _min)

var _value: float = 0.0
var _last_value: float = 0.0
var _max: float = 100.0
var _min: float = 0.0

## The current value. Setting it clamps to [min, max] and emits signals.
var value: float:
	get:
		return _value
	set(new_value):
		_value = clampf(new_value, _min, _max)
		_check()

## The maximum allowed value.
var max: float:
	get:
		return _max
	set(new_max):
		_max = new_max
		_value = minf(_value, _max)
		_check()

## The minimum allowed value.
var min: float:
	get:
		return _min
	set(new_min):
		_min = new_min
		_value = maxf(_value, _min)
		_check()

func _init() -> void:
	_value = starting_value
	_last_value = starting_value
	_max = starting_max
	_min = starting_min

## Set the value without triggering change notifications.
func set_without_notify(amount: float) -> void:
	_value = amount
	_last_value = amount

## Set the value with clamping and notifications.
func set_value(amount: float) -> void:
	_value = clampf(amount, _min, _max)
	_check()

## Set the value to the minimum.
func deplete() -> void:
	_value = _min
	_check()

## Set the value to the maximum.
func fill() -> void:
	if _value != _max:
		_value = _max
	_check()

## Returns true if the value is at least `amount`.
func has(amount: float) -> bool:
	return _value >= amount

## Attempts to charge (subtract) `amount`. Returns true if successful.
func charge(amount: float) -> bool:
	if _value >= amount:
		take(amount)
		return true
	return false

## Subtract `amount` from the value, clamped to min.
func take(amount: float) -> void:
	if _value <= _min:
		return
	_value = maxf(_value - amount, _min)
	_check()

## Add `amount` to the value, clamped to max.
func give(amount: float) -> void:
	if _value >= _max:
		return
	_value = minf(_value + amount, _max)
	_check()

## Set the minimum value and clamp current value if needed.
func set_min(amount: float) -> void:
	_min = amount
	_value = maxf(_value, _min)
	_check()

## Set the maximum value and clamp current value if needed.
func set_max(amount: float) -> void:
	_max = amount
	_value = minf(_value, _max)
	_check()

func _check() -> void:
	if _last_value != _value:
		_last_value = _value
		on_changed.emit(_value)
	if _value <= _min:
		on_exhaust.emit(_value)
	if _value >= _max:
		on_full.emit(_value)