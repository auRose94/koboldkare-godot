# autoloaded by Godot Engine for modding purposes
# Kobold Kare - Ported and Reemed #
# This is a complex plugin class file that interacts heavily with Steamworks, 
# Addressables, and Unity Editor functionality. Significant portions of this code are platform-specific (Unity/Steam)
# and have been removed or adapted for Godot compatibility.

@tool
class ModContent:
	## Constants
	const UNIQUE_STRING = "mod_unique_string"


## Enums
enum PluginError {
	PluginErrorUnknown = 0,
	PlatformNotSupported = 1,
	FailedToGetAppId = 2,
	RequiresRemoteStorageAuthCode = 3,
}

enum ModContentType {
	None = 0,
	Character = 1,
	Item = 2,
	Environment = 3,
	Equipment = 4,
	Companion = 5,
	Creature = 6,
	Location = 7,
	Utility = 8,

}


# Used by the game to determine if a mod is available.
enum GameVersion {
	Default = 0,
	KoboldKing = 1,
	CharacterUpdate = 2,
	CosmeticItemUpdate = 3,
	RecipeIngredientUpdate = 4,
}

# Used by the game to determine if a mod is required.
enum RequiredMod {
	None = 0,
	KoboldKing = 1,
	CharacterUpdate = 2,
	CosmeticItemUpdate = 3,
	RecipeIngredientUpdate = 4,
}

# Used by the game to determine if a mod is compatible with current content.
enum CompatibilityLevel {
	Low = 0,
	Medium = 1,
	High = 2,
	Extreme = 3,
}


## Configuration Storage Keys
const CONFIG_KEY_MOD_METADATA = "mod_metadata"

## Godot Autoload Key for Mod Content
var mod_content_key: StringName = ProjectSettings.globalize_path("kobold_kare_plugin_version")