extends Node
## Replaces Photon.Pun interfaces for single-player Godot.
## Networking is omitted; these are placeholder methods.

# Original IPunObservable
func on_photon_serialize_view(stream, info):
    pass

# Original IPunOwnershipCallbacks
func on_ownership_request(target_view, requesting_player):
    pass

func on_ownership_transfered(target_view, previous_owner):
    pass

func on_ownership_transfer_failed(target_view, sender_of_failed_request):
    pass

# Original IPunInstantiateMagicCallback
func on_photon_instantiate(info):
    pass

# Original IPunPrefabPool
func instantiate(prefab_id, position, rotation):
    var scene = ResourceLoader.load(prefab_id)
    if scene == null:
        push_error("Prefab %s not found" % prefab_id)
        return null
    var instance = scene.instantiate()
    if instance is Node3D:
        instance.transform.origin = position
        instance.transform.basis = Basis(rotation)
    elif instance is Node2D:
        instance.position = position
        # Convert Quaternion to 2D rotation (use y component as placeholder)
        instance.rotation_degrees = rad_to_deg(rotation.y)
    return instance

func destroy(game_object):
    pass

func _ready():
    # Nothing to initialize for single-player.
    pass