extends Node3D
# Empirical check: how does Godot 4.7 interpret .tscn Transform3D(...) numbers?
# We emit math rotZ(+90deg) as rows: (0,-1,0, 1,0,0, 0,0,1).
# If first-three-floats = basis.x (axis image of e_x), e_x maps to (0,-1,0).
# If they were the axes' transposed storage, e_x maps to (0, 1, 0).

func _ready() -> void:
	var probe: Node3D = $Probe
	var b: Basis = probe.transform.basis
	print("basis.x=", b.x, " basis.y=", b.y, " basis.z=", b.z)
	var mapped: Vector3 = b * Vector3(1, 0, 0)
	print("basis * e_x = ", mapped)
	if mapped.x < 0:
		print("VERDICT: rows-as-axes -> exporter row emission is TRANSPOSED (inverse rotations)")
	else:
		print("VERDICT: emission matches Godot interpretation (not transposed)")
	get_tree().quit(0)
