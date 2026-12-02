extends Node

## One-shot verification for the faithful Easing port (Tween.js / Easing.cs).
## Run headless as a scene:
##   godot --headless --path . res://tests/tools_test_easing.tscn
## Reference values are hand-derived from KoboldKare's Easing.cs constants
## (Back s=1.70158 s2=2.5949095, Exponential 1024-base, Elastic period 0.4).
## Prints PASS/FAIL per assertion, quits with exit code 1 on any FAIL.

var failures: int = 0
var checks: int = 0

func check_float(what: String, got: float, expected: float, tolerance: float = 0.000000001) -> void:
	checks += 1
	if absf(got - expected) <= tolerance:
		print("PASS  %s: %.12f == %.12f" % [what, got, expected])
	else:
		failures += 1
		print("FAIL  %s: got %.17g expected %.17g (tol %g)" % [what, got, expected, tolerance])

func check_bool(what: String, got: bool) -> void:
	checks += 1
	if got:
		print("PASS  %s" % [what])
	else:
		failures += 1
		print("FAIL  %s" % [what])

func check_int(what: String, got: int, expected: int) -> void:
	checks += 1
	if got == expected:
		print("PASS  %s: %d == %d" % [what, got, expected])
	else:
		failures += 1
		print("FAIL  %s: got %d expected %d" % [what, got, expected])

func _ready() -> void:
	print("== Easing verification (faithful Tween.js / Easing.cs port) ==")

	# Linear
	check_float("linear(0.5)", Easing.linear(0.5), 0.5, 0.0)

	# Quadratic — InOut(0.25)=0.125 is the exact value the old smoothstep
	# stub got wrong (it returned 0.15625 = t^2*(3-2t)).
	check_float("Quadratic.In(0.5)", Easing.Quadratic.In(0.5), 0.25, 0.0)
	check_float("Quadratic.Out(0.5)", Easing.Quadratic.Out(0.5), 0.75, 0.0)
	check_float("Quadratic.InOut(0.25) [old stub bug]", Easing.Quadratic.InOut(0.25), 0.125, 0.0)
	check_float("Quadratic.Bezier(0.5, 0.5)", Easing.Quadratic.Bezier(0.5, 0.5), 0.5, 0.0)

	# Back — both overshoot constants from Easing.cs must be in play.
	check_float("Back.In(0.5) [s=1.70158]", Easing.Back.In(0.5), -0.0876975)
	check_float("Back.Out(0.5) [s=1.70158]", Easing.Back.Out(0.5), 1.0876975)
	check_float("Back.InOut(0.25) [s2=2.5949095]", Easing.Back.InOut(0.25), -0.09968184375)

	# Bounce — piecewise 7.5625/(x/2.75) ladder.
	check_float("Bounce.Out(0.5)", Easing.Bounce.Out(0.5), 0.765625)
	check_float("Bounce.In(0.5)", Easing.Bounce.In(0.5), 0.234375)
	check_float("Bounce.InOut(0.25)", Easing.Bounce.InOut(0.25), 0.1171875)

	# Exponential — 1024-base with endpoint guards.
	check_float("Exponential.In(1.0) [1024^0]", Easing.Exponential.In(1.0), 1.0, 0.0)
	check_float("Exponential.Out(1.0) [t==1 guard]", Easing.Exponential.Out(1.0), 1.0, 0.0)
	check_float("Exponential.InOut(1.0) [t==1 guard]", Easing.Exponential.InOut(1.0), 1.0, 0.0)
	check_float("Exponential.In(0.0) [t==0 guard]", Easing.Exponential.In(0.0), 0.0, 0.0)
	check_float("Exponential.In(0.75) [1024^(t-1)=2^-2.5]", Easing.Exponential.In(0.75), 0.1767766952966369)
	check_float("Exponential.InOut(0.75) [0.5*(2-2^-5)]", Easing.Exponential.InOut(0.75), 0.984375, 0.0)

	# Elastic — period 0.4 makes the sine argument at t=0.5 exactly one full
	# turn (2*pi -> sin ~ 0); Elastic.In(0.25) collapses to exactly 2^-8.
	check_float("Elastic.Out(0.5) [period 0.4 -> sin(2*pi)=0]", Easing.Elastic.Out(0.5), 1.0)
	check_float("Elastic.In(0.5) [period 0.4 -> sin(-3*pi)=0]", Easing.Elastic.In(0.5), 0.0)
	check_float("Elastic.In(0.25) [2^-7.5*sin(-4.25*pi)=2^-8]", Easing.Elastic.In(0.25), 0.00390625)

	# Name-lookup helper.
	check_float("get_easing(bounce.out)(0.5)", Easing.get_easing("bounce.out").call(0.5), 0.765625)
	check_float("get_easing(Linear)(0.5)", Easing.get_easing("Linear").call(0.5), 0.5, 0.0)
	check_bool("get_easing(unknown) falls back to linear", Easing.get_easing("not-an-easing") == Easing.linear)
	check_int("get_easing_names() size (1 linear + 10 families x 3)", Easing.get_easing_names().size(), 31)

	print("== ", checks - failures, "/", checks, " checks passed ==")
	if failures > 0:
		print("RESULT: FAIL (", failures, " assertion(s) failed)")
		get_tree().quit(1)
	else:
		print("RESULT: PASS")
		get_tree().quit(0)
