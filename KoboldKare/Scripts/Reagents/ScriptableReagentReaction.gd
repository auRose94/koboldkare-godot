extends Resource
class_name ScriptableReagentReaction

@export var reactions: Array = []
@export var reactants: Array = []
@export var products: Array = []

func do_reaction(container) -> void:
	if reactants.is_empty():
		return
	var min_reactant: Reactant = reactants[0]
	var min_reactant_volume_ratio: float = container.get_volume_of(min_reactant.reactant) / max(min_reactant.coefficient, 0.001)

	for reactant in reactants:
		if reactant.coefficient == 0:
			continue
		var reactant_volume_ratio: float = container.get_volume_of(reactant.reactant) / reactant.coefficient
		if reactant_volume_ratio < min_reactant_volume_ratio:
			min_reactant = reactant
			min_reactant_volume_ratio = reactant_volume_ratio

	if is_equal_approx(min_reactant_volume_ratio, 0.0):
		return

	for reactant in reactants:
		var reactant_volume: float = container.get_volume_of(reactant.reactant)
		container.override_reagent(reactant.reactant, reactant_volume - min_reactant_volume_ratio * reactant.coefficient)

	for product in products:
		container.get_contents().add_mix(ReagentDatabase.get_id(product.reactant), min_reactant_volume_ratio * product.coefficient)

	for reaction in reactions:
		if reaction != null and reaction.has_method("react"):
			reaction.react(container)

# Inner class for reactant/product definitions
class Reactant:
	var reactant: Resource
	var coefficient: float = 1.0

# Base class for additional reactions (polymorphic)
class SecondaryReaction:
	func react(container: Resource) -> void:
		pass