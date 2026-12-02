extends RefCounted

## Easing - Complete easing function library ported from Tween.js
## MIT License - https://github.com/sole/tween.js
## All standard easing types with In/Out/InOut variants
## Faithful port of KoboldKare/Packages/com.naelstrof.easing/Easing.cs
## (replaces the former smoothstep stub that lived here).

class_name Easing

## Linear easing
static func linear(k: float) -> float:
	return k

## Quadratic easing
class Quadratic:
	static func In(k: float) -> float:
		return k * k

	static func Out(k: float) -> float:
		return k * (2.0 - k)

	static func InOut(k: float) -> float:
		k *= 2.0
		if k < 1.0:
			return 0.5 * k * k
		k -= 1.0
		return -0.5 * (k * (k - 2.0) - 1.0)

	static func Bezier(k: float, c: float) -> float:
		return c * 2.0 * k * (1.0 - k) + k * k

## Cubic easing
class Cubic:
	static func In(k: float) -> float:
		return k * k * k

	static func Out(k: float) -> float:
		k -= 1.0
		return 1.0 + k * k * k

	static func InOut(k: float) -> float:
		k *= 2.0
		if k < 1.0:
			return 0.5 * k * k * k
		k -= 2.0
		return 0.5 * (k * k * k + 2.0)

## Quartic easing
class Quartic:
	static func In(k: float) -> float:
		return k * k * k * k

	static func Out(k: float) -> float:
		k -= 1.0
		return 1.0 - k * k * k * k

	static func InOut(k: float) -> float:
		k *= 2.0
		if k < 1.0:
			return 0.5 * k * k * k * k
		k -= 2.0
		return -0.5 * (k * k * k * k - 2.0)

## Quintic easing
class Quintic:
	static func In(k: float) -> float:
		return k * k * k * k * k

	static func Out(k: float) -> float:
		k -= 1.0
		return 1.0 + k * k * k * k * k

	static func InOut(k: float) -> float:
		k *= 2.0
		if k < 1.0:
			return 0.5 * k * k * k * k * k
		k -= 2.0
		return 0.5 * (k * k * k * k * k + 2.0)

## Sinusoidal easing
class Sinusoidal:
	static func In(k: float) -> float:
		return 1.0 - cos(k * PI / 2.0)

	static func Out(k: float) -> float:
		return sin(k * PI / 2.0)

	static func InOut(k: float) -> float:
		return 0.5 * (1.0 - cos(PI * k))

## Exponential easing
class Exponential:
	static func In(k: float) -> float:
		return 0.0 if k == 0.0 else pow(1024.0, k - 1.0)

	static func Out(k: float) -> float:
		return 1.0 if k == 1.0 else 1.0 - pow(2.0, -10.0 * k)

	static func InOut(k: float) -> float:
		if k == 0.0:
			return 0.0
		if k == 1.0:
			return 1.0
		k *= 2.0
		if k < 1.0:
			return 0.5 * pow(1024.0, k - 1.0)
		return 0.5 * (-pow(2.0, -10.0 * (k - 1.0)) + 2.0)

## Circular easing
class Circular:
	static func In(k: float) -> float:
		return 1.0 - sqrt(1.0 - k * k)

	static func Out(k: float) -> float:
		k -= 1.0
		return sqrt(1.0 - k * k)

	static func InOut(k: float) -> float:
		k *= 2.0
		if k < 1.0:
			return -0.5 * (sqrt(1.0 - k * k) - 1.0)
		k -= 2.0
		return 0.5 * (sqrt(1.0 - k * k) + 1.0)

## Elastic easing
class Elastic:
	static func In(k: float) -> float:
		if k == 0.0:
			return 0.0
		if k == 1.0:
			return 1.0
		k -= 1.0
		return -pow(2.0, 10.0 * k) * sin((k - 0.1) * (2.0 * PI) / 0.4)

	static func Out(k: float) -> float:
		if k == 0.0:
			return 0.0
		if k == 1.0:
			return 1.0
		return pow(2.0, -10.0 * k) * sin((k - 0.1) * (2.0 * PI) / 0.4) + 1.0

	static func InOut(k: float) -> float:
		if k == 0.0:
			return 0.0
		if k == 1.0:
			return 1.0
		k *= 2.0
		if k < 1.0:
			k -= 1.0
			return -0.5 * pow(2.0, 10.0 * k) * sin((k - 0.1) * (2.0 * PI) / 0.4)
		k -= 1.0
		return pow(2.0, -10.0 * k) * sin((k - 0.1) * (2.0 * PI) / 0.4) * 0.5 + 1.0

## Back easing
class Back:
	static var s = 1.70158
	static var s2 = 2.5949095

	static func In(k: float) -> float:
		return k * k * ((s + 1.0) * k - s)

	static func Out(k: float) -> float:
		k -= 1.0
		return k * k * ((s + 1.0) * k + s) + 1.0

	static func InOut(k: float) -> float:
		k *= 2.0
		if k < 1.0:
			return 0.5 * (k * k * ((s2 + 1.0) * k - s2))
		k -= 2.0
		return 0.5 * (k * k * ((s2 + 1.0) * k + s2) + 2.0)

## Bounce easing
class Bounce:
	static func In(k: float) -> float:
		return 1.0 - Out(1.0 - k)

	static func Out(k: float) -> float:
		if k < (1.0 / 2.75):
			return 7.5625 * k * k
		elif k < (2.0 / 2.75):
			k -= (1.5 / 2.75)
			return 7.5625 * k * k + 0.75
		elif k < (2.5 / 2.75):
			k -= (2.25 / 2.75)
			return 7.5625 * k * k + 0.9375
		else:
			k -= (2.625 / 2.75)
			return 7.5625 * k * k + 0.984375

	static func InOut(k: float) -> float:
		if k < 0.5:
			return In(k * 2.0) * 0.5
		return Out(k * 2.0 - 1.0) * 0.5 + 0.5

## Utility: Get easing function by name
static func get_easing(name: String) -> Callable:
	match name.to_lower():
		"linear":
			return linear
		"quadratic.in", "quad.in":
			return Quadratic.In
		"quadratic.out", "quad.out":
			return Quadratic.Out
		"quadratic.inout", "quadratic.in_out", "quad.inout", "quad.in_out":
			return Quadratic.InOut
		"cubic.in":
			return Cubic.In
		"cubic.out":
			return Cubic.Out
		"cubic.inout", "cubic.in_out":
			return Cubic.InOut
		"quartic.in", "quart.in":
			return Quartic.In
		"quartic.out", "quart.out":
			return Quartic.Out
		"quartic.inout", "quartic.in_out", "quart.inout", "quart.in_out":
			return Quartic.InOut
		"quintic.in", "quint.in":
			return Quintic.In
		"quintic.out", "quint.out":
			return Quintic.Out
		"quintic.inout", "quintic.in_out", "quint.inout", "quint.in_out":
			return Quintic.InOut
		"sinusoidal.in", "sine.in":
			return Sinusoidal.In
		"sinusoidal.out", "sine.out":
			return Sinusoidal.Out
		"sinusoidal.inout", "sinusoidal.in_out", "sine.inout", "sine.in_out":
			return Sinusoidal.InOut
		"exponential.in", "expo.in":
			return Exponential.In
		"exponential.out", "expo.out":
			return Exponential.Out
		"exponential.inout", "exponential.in_out", "expo.inout", "expo.in_out":
			return Exponential.InOut
		"circular.in", "circ.in":
			return Circular.In
		"circular.out", "circ.out":
			return Circular.Out
		"circular.inout", "circular.in_out", "circ.inout", "circ.in_out":
			return Circular.InOut
		"elastic.in":
			return Elastic.In
		"elastic.out":
			return Elastic.Out
		"elastic.inout", "elastic.in_out":
			return Elastic.InOut
		"back.in":
			return Back.In
		"back.out":
			return Back.Out
		"back.inout", "back.in_out":
			return Back.InOut
		"bounce.in":
			return Bounce.In
		"bounce.out":
			return Bounce.Out
		"bounce.inout", "bounce.in_out":
			return Bounce.InOut
		_:
			return linear

## Get all available easing names
static func get_easing_names() -> Array[String]:
	return [
		"Linear",
		"Quadratic.In", "Quadratic.Out", "Quadratic.InOut",
		"Cubic.In", "Cubic.Out", "Cubic.InOut",
		"Quartic.In", "Quartic.Out", "Quartic.InOut",
		"Quintic.In", "Quintic.Out", "Quintic.InOut",
		"Sinusoidal.In", "Sinusoidal.Out", "Sinusoidal.InOut",
		"Exponential.In", "Exponential.Out", "Exponential.InOut",
		"Circular.In", "Circular.Out", "Circular.InOut",
		"Elastic.In", "Elastic.Out", "Elastic.InOut",
		"Back.In", "Back.Out", "Back.InOut",
		"Bounce.In", "Bounce.Out", "Bounce.InOut"
	]

## Convenience: Apply easing to a tween
static func tween_property(obj: Object, property: String, start_val: Variant, end_val: Variant, duration: float, easing_name: String = "Cubic.Out") -> Tween:
	var tween = obj.create_tween()
	tween.tween_property(obj, property, end_val, duration).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	return tween
