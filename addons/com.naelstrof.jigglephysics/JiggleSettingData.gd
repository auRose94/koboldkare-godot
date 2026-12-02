class_name JiggleSettingsData
extends RefCounted

var _friction: float = 0.0
var friction: float:
	get:
		return _friction
	set(value):
		_friction = value
		friction_one_minus = 1.0 - _friction

var _air_drag: float = 0.0
var air_drag: float:
	get:
		return _air_drag
	set(value):
		_air_drag = value
		air_drag_one_minus = 1.0 - _air_drag

var _angle_elasticity: float = 0.0
var angle_elasticity: float:
	get:
		return _angle_elasticity
	set(value):
		_angle_elasticity = value
		squared_angle_elasticity = _angle_elasticity * _angle_elasticity

var _length_elasticity: float = 0.0
var length_elasticity: float:
	get:
		return _length_elasticity
	set(value):
		_length_elasticity = value
		squared_length_elasticity = _length_elasticity * _length_elasticity

var _elasticity_soften: float = 0.0
var elasticity_soften: float:
	get:
		return _elasticity_soften
	set(value):
		_elasticity_soften = value
		double_elasticity_soften = _elasticity_soften * 2.0

var gravity_multiplier: float = 0.0
var blend: float = 0.0
var radius_multiplier: float = 0.0

var squared_angle_elasticity: float = 0.0
var squared_length_elasticity: float = 0.0
var air_drag_one_minus: float = 0.0
var friction_one_minus: float = 0.0
var double_elasticity_soften: float = 0.0

static func lerp(a: JiggleSettingsData, b: JiggleSettingsData, t: float) -> JiggleSettingsData:
	var result = JiggleSettingsData.new()
	result.gravity_multiplier = a.gravity_multiplier + (b.gravity_multiplier - a.gravity_multiplier) * t
	result.friction = a.friction + (b.friction - a.friction) * t
	result.angle_elasticity = a.angle_elasticity + (b.angle_elasticity - a.angle_elasticity) * t
	result.blend = a.blend + (b.blend - a.blend) * t
	result.air_drag = a.air_drag + (b.air_drag - a.air_drag) * t
	result.length_elasticity = a.length_elasticity + (b.length_elasticity - a.length_elasticity) * t
	result.elasticity_soften = a.elasticity_soften + (b.elasticity_soften - a.elasticity_soften) * t
	result.radius_multiplier = a.radius_multiplier + (b.radius_multiplier - a.radius_multiplier) * t
	return result