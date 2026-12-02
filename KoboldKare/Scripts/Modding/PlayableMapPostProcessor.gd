extends ModPostProcessor
# PlayableMapPostProcessor.gd
# Ported from Unity C# script to Godot 4 GDScript.
# Simplified for single-player: no Addressables, no async, no Photon.

# Inner class to hold a pair of ModStub and PlayableMap
class MapPair:
    var stub: Variant
    var playable_map: Variant

    func _init(p_stub = null, p_map = null) -> void:
        stub = p_stub
        playable_map = p_map

# Static list of added playable maps
static var added_playable_maps: Array = []

# Static method to unload all maps
static func unload_all_maps() -> void:
    for pair in added_playable_maps:
        # In original, this would disable mod assets; simplified to just clear
        pass
    added_playable_maps.clear()

# Called when the node enters the scene tree
func _ready() -> void:
    # Call base class _ready if it exists
    super._ready()
    # Load inherent playable maps (simulated from a resource folder)
    _load_inherent_maps()

# Load inherent maps from a predefined folder or resource list
func _load_inherent_maps() -> void:
    # In Unity, this used Addressables; here we load from a known directory
    var map_paths: Array[String] = [
        "res://Maps/InherentMap1.tres",
        "res://Maps/InherentMap2.tres"
    ]
    for path in map_paths:
        var map: PlayableMap = load(path) as PlayableMap
        if map:
            load_inherent_playable_map(map)

# Adds a playable map to the database
func load_inherent_playable_map(playable_map: PlayableMap) -> void:
    PlayableMapDatabase.add_playable_map(playable_map)

# Deep copy a preview Texture2D to a new ImageTexture
func deep_copy_texture(src: Texture2D) -> ImageTexture:
    if not src:
        return null
    var copy_tex: Image = src.get_image()
    return ImageTexture.create_from_image(copy_tex)

# Deep copy a PlayableMap resource
func deep_copy_playable_map(src: PlayableMap) -> PlayableMap:
    var copy: PlayableMap = src.duplicate()
    var new_tex: ImageTexture = deep_copy_texture(src.get_preview())
    if new_tex:
        copy.set_preview(new_tex)
    return copy

# Simplified mod handling: loads a map from a resource path and adds it
func handle_mod(mod_data: ModManager.ModInfoData, resource_path: String) -> void:
    var map: PlayableMap = load(resource_path) as PlayableMap
    if not map:
        return
    # Check if this mod is already added
    for pair in added_playable_maps:
        if pair.stub.get_represented_by(mod_data):
            return
    var copy: PlayableMap = deep_copy_playable_map(map)
    copy.stub = ModManager.ModStub.new(mod_data)
    PlayableMapDatabase.add_playable_map(copy)
    added_playable_maps.append(MapPair.new(copy, ModManager.ModStub.new(mod_data)))

# The original had HandleAddressableMod; we replace with handle_mod above
# This method is kept for compatibility but not used in single-player
func handle_addressable_mod(data: ModManager.ModInfoData, locator: Variant) -> void:
    # Simplified: assume locator has a path
    var path: String = locator.get_path()
    handle_mod(data, path)
