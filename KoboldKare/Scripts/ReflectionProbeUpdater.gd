# ReflectionProbeUpdater.gd
extends Node

@export var probes: Array[ReflectionProbe] = []

func _ready():
    await get_tree().process_frame
    for probe in probes:
        pass  # update_mode stubbed
        # Godot doesn't have direct equivalent constants for Unity rendering features, 
        # so some lines are kept as comments or simplified.
        # p.GetComponent<HDAdditionalReflectionData>().resolution = PlanarReflectionAtlasResolution.PlanarReflectionResolution64;
        await get_tree().process_frame # Equivalent to yield return new WaitForEndOfFrame();