extends Resource
class_name GameEventGenes

## A game event that carries a KoboldGenes resource.
signal triggered(genes)

## Emit the event with the given genes.
func trigger(genes):
	triggered.emit(genes)
