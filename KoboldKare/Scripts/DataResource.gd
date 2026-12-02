class_name DataResource
extends Resource
## Generic Resource container for a Unity ScriptableObject (.asset) that has no
## ported .gd resource class yet.
##
## Authoring writes one .tres per source .asset (reagents, plants, reactions,
## status effects, audio packs, …) so the VALUES survive the port and phase-3
## scripts can load them. `unity_class` is the original C# class; `fields` is
## the full serialized field set as named Variants (Vectors, Colors, numbers,
## strings, nested dicts/lists, asset GUID refs).

@export var unity_class: String = ""
@export var unity_guid: String = ""
@export var fields: Dictionary = {}