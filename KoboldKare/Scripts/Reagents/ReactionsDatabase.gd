extends RefCounted
class_name ReactionsDatabase

## Ported from Unity ReactionsDatabase.cs (Database<ScriptableReagentReaction>).
## Assets keyed by name; DoReactions invokes the LAST registered reaction
## object per name (C# `pair.value[^1].obj.DoReaction(container)`).

static var _by_name: Dictionary = {}   # name -> ScriptableReagentReaction (last wins)
static var _sorted_names: Array = []

static func add_asset(reaction: Resource, stub = null) -> void:
	if reaction == null:
		return
	var key: String = reaction.resource_name
	if not _by_name.has(key):
		_sorted_names.append(key)
		_sorted_names.sort()
	_by_name[key] = reaction

static func remove_asset(reaction: Resource, stub = null) -> void:
	if reaction == null:
		return
	var key: String = reaction.resource_name
	if _by_name.has(key):
		_by_name.erase(key)
		_sorted_names.erase(key)

static func do_reactions(container, introduced_reactant = null) -> void:
	for name in _sorted_names:
		var reaction = _by_name[name]
		if reaction != null and reaction.has_method("do_reaction"):
			reaction.do_reaction(container)

static func get_assets() -> Array:
	var out: Array = []
	for name in _sorted_names:
		out.append(_by_name[name])
	return out
