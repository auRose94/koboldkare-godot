#autoload/resources/user_content/project/map_loading_interop.gd
class MapLoaderInterop:

    ## Maps to old static event names
    signal map_loader_delegate(path: String)

    ## Emitted when a map load has been explicitly requested by another system.
    signal on_map_start_load(path: String, Dictionary)


# This class mimics the original C# static utility class structure using autoloading and signals in Godot 4.
# It should be added to Project Settings -> AutoLoad (autoload/resources/user_content/project/map_loading_interop.gd)

## Call this function when the game needs to load a map explicitly.
## This should be connected externally (e.g., in GameState/WorldManager's logic).
## Replaces the old static methods and delegates with signals and autoloading singletons.
static func request_map_load(path: String) -> Dictionary: # Simplified return type, no boxed object needed.
    # The original C# code used static fields/delegates for event handling.
    # We replace these with signals on the autoload singleton.

    if Engine.get_main_loop() is SceneTree:
        return {} # Placeholder for actual map loader delegate logic
    else:
        push_warning("Cannot load map, Interop system not initialized.")
        return {}