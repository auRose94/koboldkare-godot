extends Node
## InputTableCreator - Godot port of Unity's InputTableCreator.
## Provides static arrays of input controls and search directories for localization.

const search_directories := [
	"res://assets/Xelu_Free_Controller&Key_Prompts/Keyboard & Mouse/Light",
	"res://assets/Xelu_Free_Controller&Key_Prompts/Xbox One",
	"res://assets/Xelu_Free_Controller&Key_Prompts/PS4",
]

const control_list := [
	"<Keyboard>/a",
	"<Keyboard>/b",
	"<Keyboard>/c",
	"<Keyboard>/d",
	"<Keyboard>/e",
	"<Keyboard>/f",
	"<Keyboard>/g",
	"<Keyboard>/h",
	"<Keyboard>/i",
	"<Keyboard>/j",
	"<Keyboard>/k",
	"<Keyboard>/l",
	"<Keyboard>/m",
	"<Keyboard>/n",
	"<Keyboard>/o",
	"<Keyboard>/p",
	"<Keyboard>/q",
	"<Keyboard>/r",
	"<Keyboard>/s",
	"<Keyboard>/t",
	"<Keyboard>/u",
	"<Keyboard>/v",
	"<Keyboard>/w",
	"<Keyboard>/x",
	"<Keyboard>/y",
	"<Keyboard>/z",
	"<Keyboard>/1",
	"<Keyboard>/2",
	"<Keyboard>/3",
	"<Keyboard>/4",
	"<Keyboard>/5",
	"<Keyboard>/6",
	"<Keyboard>/7",
	"<Keyboard>/8",
	"<Keyboard>/9",
	"<Keyboard>/0",
	"<Keyboard>/backspace",
	"<Keyboard>/backquote",
	"<Keyboard>/tab",
	"<Keyboard>/capsLock",
	"<Keyboard>/leftShift",
	"<Keyboard>/leftCtrl",
	"<Keyboard>/rightShift",
	"<Keyboard>/rightCtrl",
	"<Keyboard>/ctrl",
	"<Keyboard>/shift",
	"<Keyboard>/leftMeta",
	"<Keyboard>/rightMeta",
	"<Keyboard>/meta",
	"<Keyboard>/leftAlt",
	"<Keyboard>/rightAlt",
	"<Keyboard>/alt",
	"<Keyboard>/space",
]

static func get_control_list() -> Array:
	return control_list

static func get_search_directories() -> Array:
	return search_directories
