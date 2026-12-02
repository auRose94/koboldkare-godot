## Ported Unity->Godot stub for NaughtyList.
## Stub: compiles clean; behavior TODO.

class_name NaughtyList
extends Object

@export var bad_words: Array[String] = []

func contains_bad_word(text: String) -> bool:
	return false

func censor(text: String, replacement: String = "***") -> String:
	return text
