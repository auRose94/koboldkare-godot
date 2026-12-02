extends ConsumptionDiscreteTrigger
class_name StrengthGivingConsumption

## C# StrengthGivingConsumption: each discrete trigger permanently adds one
## grab slot (cap 255) and spawns a floating info text above the kobold for 5s
## (originally a networked floater prefab — TODO(rpc): wire a local floater
## scene when the prefab pool exists; the grab bonus works without it).

@export var floater_info_prefab: PackedScene

func on_trigger(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	ctx.genes.grab_count = mini(ctx.genes.grab_count + 1, 255)
	if k != null and floater_info_prefab != null and k.is_inside_tree():
		var floater = floater_info_prefab.instantiate()
		k.get_tree().root.add_child.call_deferred(floater)
		if floater is Node3D:
			floater.global_position = k.global_position + Vector3.UP * 0.5
		var timer: SceneTreeTimer = k.get_tree().create_timer(5.0)
		timer.timeout.connect(floater.queue_free)
	super.on_trigger(k, scriptable_reagent, ctx)