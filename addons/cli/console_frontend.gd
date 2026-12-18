class_name ConsoleFrontend
extends CliFrontend

## In-game console frontend. Tokenizes a line string, never quits the process,
## and optionally redirects output to panel sinks on CliContext.
var line: String = ""
var out_sink: Callable = Callable()
var err_sink: Callable = Callable()


func _init(command_line: String = "", stdout: Callable = Callable(), stderr: Callable = Callable()) -> void:
	line = command_line
	out_sink = stdout
	err_sink = stderr


func apply_policy(context: CliContext) -> void:
	if context == null:
		return
	context.frontend = CliContext.Frontend.CONSOLE
	context.allow_quit = false
	if out_sink.is_valid():
		context.out_sink = out_sink
	if err_sink.is_valid():
		context.err_sink = err_sink


func tokens_for(context: CliContext) -> PackedStringArray:
	apply_policy(context)
	return LineTokenizer.tokenize(line)


func prepare(context: CliContext) -> Dictionary:
	apply_policy(context)
	return LineTokenizer.parse(line)
