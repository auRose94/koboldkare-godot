class_name AnimationMotion
extends Resource

@export var X: Curve = create_default_curve()
@export var Y: Curve = create_default_curve()
@export var Z: Curve = create_default_curve()
@export var scale: Vector3 = Vector3.ZERO
@export var timescale: Vector3 = Vector3.ONE
@export var offset: Vector3 = Vector3.ZERO
@export var RX: Curve = create_default_curve()
@export var RY: Curve = create_default_curve()
@export var RZ: Curve = create_default_curve()
@export var scaleR: Vector3 = Vector3.ZERO
@export var timescaleR: Vector3 = Vector3.ONE
@export var offsetR: Vector3 = Vector3.ZERO


static func create_default_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(1, 0))
	return curve