extends Node
class_name CheatsProcessor

signal output_changed(new_output: String)

const MAX_LENGTH = 10000

static var instance: CheatsProcessor
static var cheats_enabled: bool = false

var command_output: String = ""
var commands: Array = []

class CheatCommand:
    var arg0: String
    var help: String

    func _init(p_arg0: String, p_help: String = ""):
        arg0 = p_arg0
        help = p_help

    func get_arg0() -> String:
        return arg0

    func execute(_processor: CheatsProcessor, _kobold: Node, _args: Array) -> void:
        pass

func _ready():
    if instance == null:
        instance = self
    else:
        queue_free()
        return

    command_output = ""
    # Initialize default commands (replace with actual commands)
    commands.append(CheatCommand.new("/help", "Shows available commands"))
    commands.append(CheatCommand.new("/test", "Test command"))

static func get_output() -> String:
    return instance.command_output

static func append_text(text: String) -> void:
    instance.command_output += text
    if instance.command_output.length() > MAX_LENGTH:
        instance.command_output = instance.command_output.substr(instance.command_output.length() - MAX_LENGTH)
    instance.output_changed.emit(instance.command_output)

static func add_output_changed_listener(action: Callable) -> void:
    instance.output_changed.connect(action)

static func remove_output_changed_listener(action: Callable) -> void:
    instance.output_changed.disconnect(action)

static func set_cheats_enabled(enabled: bool) -> void:
    cheats_enabled = enabled

static func get_cheats_enabled() -> bool:
    return cheats_enabled

static func get_commands() -> Array:
    return instance.commands

static func process_command(kobold: Node, command: String) -> void:
    var args: Array[String] = command.split(" ")
    instance._process_command(kobold, args)

func _process_command(kobold: Node, args: Array[String]) -> void:
    if args.size() <= 0:
        return
    if args[0].length() <= 0:
        return
    if args[0][0] != "/":
        return

    for command in commands:
        if command.get_arg0() == args[0]:
            command.execute(self, kobold, args)
            output_changed.emit(command_output)
            return

    # Command not found
    command_output += "<#ff4f00>`" + args[0] + "` Not a command. Use /help to see the available commands.</color>\n"
    if command_output.length() > MAX_LENGTH:
        command_output = command_output.substr(command_output.length() - MAX_LENGTH)
    output_changed.emit(command_output)
