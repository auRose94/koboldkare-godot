## @export var fluid_stream: FluidStream
## @export var sprite: Sprite2D
## @export var generic_reagent_container: GenericReagentContainer
## ใช้น้ำยา (fluid) จากก๊อกน้ำเหล่านั้นเพื่อสร้างสภาวะที่เอื้ออำนวยต่อการขยายตัวของรังผึ้งและฟองไข่ขนาดใหญ่ขึ้น
@tool
extends Node3D
var constructed: bool = true

# Replace Photon networking with Godot's scene management
@export var fluid_stream: FluidStream
@export var resource: Sprite2D # The sprite used to represent this faucet/machine when it is active
@export var generic_reagent_container: GenericReagentContainer # Container that provides reagents

var mechanism_active = false # Corresponds to the boolean 'firing' state in Unity.

# Overrides GetSprite method
func get_sprite(kobold: Kobold) -> Sprite2D:
    return resource

## Can I Use? @rpc (unreliable for single player, but kept structure)
func can_use(kobold: Kobold) -> bool:
    # Assuming the base class implements this check.
    if not constructed: return false
    return true

## Overrides Use method
func use():
    mechanism_active = !mechanism_active
    if mechanism_active:
        fluid_stream.on_fire(generic_reagent_container) if fluid_stream != null else null
    else:
        fluid_stream.on_end_fire() if fluid_stream != null else null