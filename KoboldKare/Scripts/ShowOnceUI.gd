extends Control


# Manages its own visibility state to ensure it only shows up once in a game run (mimics static C# behavior).
static var has_shown: bool = false

func _ready():
    if has_shown:
        visible = false # Ensures it is invisible when initialized with the class variable set.
    else:
        set("show", false)
        has_shown = true


# Mimics Unity's OnEnable() behavior, ensuring that if enabled while active in scene, it remains hidden.
func _process(delta):
    if is_inside_tree():
        visible = false

# Mimics Unity's OnDisable() behavior, setting the static state variable to true when disabled or removed from tree.
func _exit_tree():
    set("show", false)