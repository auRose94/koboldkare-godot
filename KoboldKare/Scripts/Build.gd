@tool
extends EditorScript
# This script replicates the Unity build script for Kobold Kare in Godot 4.
# It uses environment variables and command-line arguments to trigger exports.
# Usage: godot --headless --path . --script build.gd -- --platform linux|mac|windows|windows32

const SCENES := ["res://scenes/AddressableLoadingScene.tscn"]  # Adjust as needed

static func get_output_directory() -> String:
	var dir := OS.get_environment("BUILD_DIR")
	if dir.is_empty():
		push_error("BUILD_DIR environment variable not set!")
		return ""
	# Ensure trailing slash
	dir = dir.trim_suffix("/")
	return dir + "/"

static func get_is_dev_build() -> bool:
	var dev_env := OS.get_environment("DEVELOPMENT_BUILD")
	return dev_env != "" and dev_env.to_lower() != "false"

static func set_build_version() -> void:
	var version := OS.get_environment("BUILD_NUMBER")
	var date := Time.get_date_string_from_system().replace("-", ".")
	var gitcommit := OS.get_environment("GIT_COMMIT")
	if not gitcommit.is_empty() and gitcommit.length() >= 8:
		gitcommit = gitcommit.substr(0, 8)
		ProjectSettings.set_setting("application/config/version", "%s_%s" % [date, gitcommit])
	elif not version.is_empty():
		ProjectSettings.set_setting("application/config/version", version)

static func run_export(platform: String, output_path: String, debug: bool) -> int:
	var godot_binary := OS.get_executable_path()
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://")]
	if debug:
		args.append("--export-debug")
	else:
		args.append("--export-release")
	args.append(platform)
	args.append(output_path)
	var exit_code := OS.execute(godot_binary, args)
	if exit_code != 0:
		push_error("Export failed with exit code " + str(exit_code))
	else:
		print("Export succeeded: ", output_path)
	return exit_code

static func build_linux() -> void:
	var output_dir := get_output_directory()
	if output_dir.is_empty():
		return
	set_build_version()
	# Disable splash screen (optional)
	ProjectSettings.set_setting("application/boot_splash/show_image", false)
	ProjectSettings.set_setting("application/boot_splash/bg_color", Color(0, 0, 0, 1))
	var output := output_dir + "KoboldKare"
	var debug := get_is_dev_build()
	print("#### BUILDING TO ", output, " ####")
	var exit_code := run_export("Linux", output, debug)
	(Engine.get_main_loop() as SceneTree).quit(exit_code)

static func build_mac() -> void:
	var output_dir := get_output_directory()
	if output_dir.is_empty():
		return
	set_build_version()
	ProjectSettings.set_setting("application/boot_splash/show_image", false)
	ProjectSettings.set_setting("application/boot_splash/bg_color", Color(0, 0, 0, 1))
	var output := output_dir + "KoboldKare.app"
	var debug := get_is_dev_build()
	print("#### BUILDING TO ", output, " ####")
	var exit_code := run_export("macOS", output, debug)
	(Engine.get_main_loop() as SceneTree).quit(exit_code)

static func build_windows() -> void:
	var output_dir := get_output_directory()
	if output_dir.is_empty():
		return
	set_build_version()
	ProjectSettings.set_setting("application/boot_splash/show_image", false)
	ProjectSettings.set_setting("application/boot_splash/bg_color", Color(0, 0, 0, 1))
	var output := output_dir + "KoboldKare.exe"
	var debug := get_is_dev_build()
	print("#### BUILDING TO ", output, " ####")
	var exit_code := run_export("Windows Desktop", output, debug)
	(Engine.get_main_loop() as SceneTree).quit(exit_code)

static func build_windows32() -> void:
	var output_dir := get_output_directory()
	if output_dir.is_empty():
		return
	set_build_version()
	ProjectSettings.set_setting("application/boot_splash/show_image", false)
	ProjectSettings.set_setting("application/boot_splash/bg_color", Color(0, 0, 0, 1))
	var output := output_dir + "KoboldKare.exe"
	var debug := get_is_dev_build()
	print("#### BUILDING TO ", output, " ####")
	# For 32-bit, we'd need a separate export preset; here we just use the same one.
	var exit_code := run_export("Windows Desktop", output, debug)
	(Engine.get_main_loop() as SceneTree).quit(exit_code)

func _run() -> void:
	# Parse command-line arguments to determine which build to run
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("No platform specified. Use --platform linux|mac|windows|windows32")
		return
	var platform := args[0]
	match platform:
		"linux":
			build_linux()
		"mac":
			build_mac()
		"windows":
			build_windows()
		"windows32":
			build_windows32()
		_:
			push_error("Unknown platform: " + platform)
			(Engine.get_main_loop() as SceneTree).quit(4)