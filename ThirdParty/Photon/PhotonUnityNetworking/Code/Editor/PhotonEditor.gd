extends Node
# PhotonEditor.gd - Simplified conversion from Unity C# PhotonEditor to Godot 4.
# This is a placeholder for the original Unity Editor window, stripped of all
# Photon network and Unity-specific GUI code. It is intended for single-player
# projects and only preserves the structural skeleton.

# Original nested class PunWizardText (simplified to a GDScript inner class)
class PunWizardText:
	var window_title: String = "PUN Wizard"
	var setup_wizard_warning_title: String = "Warning"
	var setup_wizard_warning_message: String = "You have not yet run the Photon setup wizard! Your game won't be able to connect. See Windows -> Photon Unity Networking."
	var main_menu_button: String = "Main Menu"
	var setup_wizard_title: String = "PUN Setup"
	var setup_wizard_info: String = "Thanks for importing Photon Unity Networking.\nThis window should set you up.\n\n<b>-</b> To use an existing Photon Cloud App, enter your AppId.\n<b>-</b> To register an account or access an existing one, enter the account's mail address.\n<b>-</b> To use Photon OnPremise, skip this step."
	var email_or_app_id_label: String = "AppId or Email"
	var already_registered_info: String = "The email is registered so we can't fetch your AppId (without password).\n\nPlease login online to get your AppId and paste it above."
	var skip_registration_info: String = "Skipping? No problem:\nEdit your server settings in the PhotonServerSettings file."
	var registered_new_account_info: String = "We created a (free) account and fetched you an AppId.\nWelcome. Your PUN project is setup."
	var applied_to_settings_info: String = "Your AppId is now applied to this project."
	var setup_complete_info: String = "<b>Done!</b>\nAll connection settings can be edited in the <b>PhotonServerSettings</b> now.\nHave a look."
	var close_window_button: String = "Close"
	var skip_button: String = "Skip"
	var setup_button: String = "Setup Project"
	var cancel_button: String = "Cancel"
	var pun_wizard_label: String = "PUN Wizard"
	var settings_button: String = "Settings:"
	var setup_server_cloud_label: String = "Setup wizard for setting up your own server or the cloud."
	var warning_photon_disconnect: String = "Disconnecting PUN due to recompile. Exit PlayMode."
	var start_button: String = "Start"
	var locate_settings_button: String = "Locate PhotonServerSettings"
	var settings_highlight_label: String = "Highlights the used photon settings file in the project."
	var documentation_label: String = "Documentation:"
	var open_pdf_text: String = "Reference PDF"
	var open_pdf_tooltip: String = "Opens the local documentation pdf."
	var open_dev_net_text: String = "Doc Pages / Manual"
	var open_dev_net_tooltip: String = "Online documentation for Photon."
	var open_cloud_dashboard_text: String = "Cloud Dashboard Login"
	var open_cloud_dashboard_tooltip: String = "Review Cloud App information and statistics."
	var open_forum_text: String = "Open Forum"
	var open_forum_tooltip: String = "Online support for Photon."
	var ok_button: String = "Ok"
	var own_host_cloud_compare_label: String = "How 'my own host' compares to 'cloud'."
	var comparison_page_button: String = "Cloud versus OnPremise"
	var connection_title: String = "Connecting"
	var connection_info: String = "Connecting to the account service..."
	var error_text_title: String = "Error"
	var incorrect_rpc_list_title: String = "Warning: RPC-list becoming incompatible!"
	var incorrect_rpc_list_label: String = "Your project's RPC-list is full, so we can't add some RPCs just compiled.\n\nBy removing outdated RPCs, the list will be long enough but incompatible with older client builds!\n\nMake sure you change the game version where you use PhotonNetwork.ConnectUsingSettings()."
	var remove_outdated_rpcs_label: String = "Remove outdated RPCs"
	var full_rpc_list_title: String = "Warning: RPC-list is full!"
	var full_rpc_list_label: String = "Your project's RPC-list is too long for PUN.\n\nYou can change PUN's source to use short-typed RPC index. Look for comments 'LIMITS RPC COUNT'\n\nAlternatively, remove some RPC methods (use more parameters per RPC maybe).\n\nAfter a RPC-list refresh, make sure you change the game version where you use PhotonNetwork.ConnectUsingSettings()."
	var skip_rpc_list_update_label: String = "Skip RPC-list update"
	var pun_name_replace_title: String = "Warning: RPC-list Compatibility"
	var pun_name_replace_label: String = "PUN replaces RPC names with numbers by using the RPC-list. All clients must use the same list for that.\n\nClearing it most likely makes your client incompatible with previous versions! Change your game version or make sure the RPC-list matches other clients."
	var rpc_list_cleared: String = "Clear RPC-list"
	var server_settings_cleaned_warning: String = "Cleared the PhotonServerSettings.RpcList, which breaks compatibility with older builds. You should update the \"App Version\" in the PhotonServerSettings to avoid issues."
	var wizard_main_window_info: String = "This window should help you find important settings for PUN, as well as documentation."

# Constants (URLs)
const URL_DEV_NET: String = "https://doc.photonengine.com/en-us/pun/v2"
const URL_CLOUD_DASHBOARD: String = "https://dashboard.photonengine.com/en-US/account/signin?email="
const URL_PUN_SETTINGS: String = "https://doc.photonengine.com/en-us/pun/v2/getting-started/initial-setup"

# Enum for setup states (simplified)
enum PhotonSetupStates {
	MAIN_UI,
	REGISTER_FOR_PHOTON_CLOUD,
	EMAIL_ALREADY_REGISTERED,
	GO_EDIT_PHOTON_SERVER_SETTINGS,
	EMAIL_REGISTRATION_PENDING
}

# Variables
var scroll_pos: Vector2 = Vector2.ZERO
var preferred_size: Vector2 = Vector2(350, 400)
var background_image: Texture2D = null
var current_lang: PunWizardText = PunWizardText.new()
var custom_token: String = ""
var custom_context: String = ""
var documentation_location: String = "Assets/Photon/PhotonNetworking-Documentation.pdf"
var url_free_license: String = "https://dashboard.photonengine.com/en-US/SelfHosted"
var url_forum: String = "https://forum.photonengine.com"
var url_compare: String = "https://doc.photonengine.com/en-us/realtime/current/getting-started/onpremise-or-saas"
var url_how_to_setup: String = "https://doc.photonengine.com/en-us/onpremise/current/getting-started/photon-server-in-5min"
var url_app_id_explained: String = "https://doc.photonengine.com/en-us/realtime/current/getting-started/obtain-your-app-id"

var is_setup_wizard: bool = false
var photon_setup_state: PhotonSetupStates = PhotonSetupStates.REGISTER_FOR_PHOTON_CLOUD
var minimum_input: bool = false
var use_mail: bool = false
var use_app_id: bool = false
var use_skip: bool = false
var highlighted_settings: bool = false
var close: bool = false
var mail_or_app_id: String = ""

var last_warning: float = 0.0
var post_inspector_update: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Original Awake() logic - check for existing app id (simplified)
	if not mail_or_app_id.is_empty():
		# In the original, this would load from PhotonServerSettings
		pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	# Original Update() - close window if requested
	if close:
		# In Godot, we might queue_free() or hide()
		queue_free()

# Placeholder for OnProjectChanged
func _on_project_changed() -> void:
	# Original logic would check server settings and possibly show wizard
	pass

# Placeholder for UpdateRpcList (network-related, omitted)
func _update_rpc_list() -> void:
	# Network RPC list management removed for single-player
	pass

# Placeholder for HighlightSettings
func _highlight_settings() -> void:
	# Original would ping a resource in Unity
	pass

# Placeholder for SaveSettings
func _save_settings() -> void:
	# Original would mark Unity object dirty
	pass

# Placeholder for RegisterWithEmail (network-related, omitted)
func _register_with_email(email: String) -> void:
	# Network registration removed
	pass

# Placeholder for DisplayErrorMessage
func _display_error_message(error: String) -> void:
	# Original would show a dialog
	push_error(error)

# Placeholder for ShowRegistrationWizard (static in original)
static func _show_registration_wizard() -> void:
	# Original would open an editor window
	pass

# Placeholder for MenuItemOpenWizard (static in original)
static func _menu_item_open_wizard() -> void:
	# Original would open an editor window
	pass