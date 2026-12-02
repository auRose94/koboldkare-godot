extends Node

@export var scroll_speed: Vector2 = Vector2.ZERO;
var offset: Vector2 = Vector2.ZERO;

# The source code relies on getting a material from a child component (Image). 
# In Godot, this must be assigned manually in the editor or via script initialization.
var material: ShaderMaterial; 

func _ready():
    pass # Material assignment logic removed due to context loss. Assume it is set up externally.

func _process(delta):
    offset = Vector2(offset.x + delta * scroll_speed.x, offset.y + delta * scroll_speed.y);        
    if material:
        material.main_texture_offset = offset;