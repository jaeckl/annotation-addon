class_name CliContext
extends RefCounted

## One CLI invocation. Frontend is ARGV today; CONSOLE is reserved.
enum Frontend { ARGV, CONSOLE }

var frontend: int = Frontend.ARGV
var tokens: PackedStringArray = PackedStringArray()
var raw_tokens: PackedStringArray = PackedStringArray()
var allow_quit: bool = false
var quit_requested: bool = false
var exit_code: int = 0
var help_enabled: bool = true
var error_detail: bool = false
var messages: PackedStringArray = PackedStringArray()


func print_out(text: String) -> void:
	messages.append(text)
	print(text)


func print_err(text: String) -> void:
	messages.append(text)
	printerr(text)


func quit(code: int = 0) -> void:
	exit_code = code
	quit_requested = true
	if not allow_quit:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.quit(code)
