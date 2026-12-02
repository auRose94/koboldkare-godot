extends ReagentEffect
class_name FloaterReagentEffect

## Ported from Unity FloaterReagentEffect.cs. Spawns the floating info-text
## prefab 0.5m above the kobold and removes it after `duration` seconds.
## C# used PhotonNetwork.Instantiate/Destroy (networked); the port spawns
## locally like StrengthGivingConsumption does (TODO(rpc): network-sync the
## spawn when the multiplayer spawn API lands). If no prefab is assigned the
## effect is a no-op.

@export var floater_info_prefab: PackedScene
@export var duration: float = 5.0

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: PhotonNetwork.Instantiate(floaterInfoPrefab.photonName,
	#         k.transform.position + Vector3.up * 0.5f, Quaternion.identity)
	#     ... StartCoroutine(DestroyInSeconds(obj)) -> PhotonNetwork.Destroy.
	if kobold == null or floater_info_prefab == null or not kobold.is_inside_tree():
		return
	var obj = floater_info_prefab.instantiate()
	kobold.get_tree().root.add_child.call_deferred(obj)
	if obj is Node3D:
		obj.global_position = kobold.global_position + Vector3.UP * 0.5
	var timer: SceneTreeTimer = kobold.get_tree().create_timer(duration)
	timer.timeout.connect(obj.queue_free)

func on_validate() -> void:
	super.on_validate()
	# C#: Duration <= 1 -> 5, then floaterInfoPrefab.OnValidate() — the
	# PhotonGameobjectReference port has no on_validate to forward to, so
	# only the duration fixup remains.
	if duration <= 1.0:
		duration = 5.0
