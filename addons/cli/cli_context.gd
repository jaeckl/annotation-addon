class_name CliContext
extends RefCounted

## One CLI invocation. ARGV (OS) or CONSOLE (in-game line).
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
## Optional panel sinks. When valid, used instead of print / printerr.
var out_sink: Callable = Callable()
var err_sink: Callable = Callable()


func print_out(text: String) -> void:
	messages.append(text)
	if out_sink.is_valid():
		out_sink.call(text)
	else:
		print(text)


func print_err(text: String) -> void:
	messages.append(text)
	if err_sink.is_valid():
		err_sink.call(text)
	else:
		printerr(text)


func quit(code: int = 0) -> void:
	exit_code = code
	quit_requested = true
	if not allow_quit:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.quit(code)
