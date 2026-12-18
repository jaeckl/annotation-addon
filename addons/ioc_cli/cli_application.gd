class_name CliApplication
extends RefCounted

## Runs argv after IoC discover, and one console line when console_enabled.
## Empty user args leave the game running. Console never quits the process.
var registry: CommandRegistry
var properties: CliProperties
var mapper: FieldMapper
var last_result: CliResult = null
var ran: bool = false


func run_if_needed(container: IOCContainer = null) -> CliResult:
	if properties != null and not properties.enabled:
		return null
	var tokens := OS.get_cmdline_user_args()
	return run_tokens(tokens, true, container)


func run_tokens(tokens: PackedStringArray, allow_quit: bool = false, container: IOCContainer = null) -> CliResult:
	ran = true
	if registry == null:
		push_error("Cli: CommandRegistry is missing.")
		return CliResult.fail(2, "Cli: CommandRegistry is missing.")
	if properties != null:
		registry.help_show_hidden = properties.help_show_hidden
	var quit_ok := allow_quit and properties != null and properties.quit_after_command
	var frontend := ArgvFrontend.new(tokens, quit_ok)
	var context := _new_context()
	frontend.apply_policy(context)
	if tokens.is_empty():
		if properties != null and properties.require_command:
			var missing := CliResult.fail(2, "Cli: missing command.")
			context.print_err(missing.message)
			_finish(missing, context)
			last_result = missing
			return missing
		last_result = null
		return null
	var result := registry.invoke(tokens, context, _mapper(container))
	_finish(result, context)
	last_result = result
	return result


## In-game console: tokenize a line and invoke. Gated by cli/console_enabled.
## Always no-quit. Returns null when the console feature is off.
func run_line(line: String, container: IOCContainer = null, out_sink: Callable = Callable(), err_sink: Callable = Callable()) -> CliResult:
	if properties != null and not properties.console_enabled:
		return null
	if registry == null:
		push_error("Cli: CommandRegistry is missing.")
		return CliResult.fail(2, "Cli: CommandRegistry is missing.")
	if properties != null:
		registry.help_show_hidden = properties.help_show_hidden
	var frontend := ConsoleFrontend.new(line, out_sink, err_sink)
	var context := _new_context()
	var result := registry.invoke_with(frontend, context, _mapper(container))
	_finish(result, context)
	last_result = result
	return result


func _new_context() -> CliContext:
	var context := CliContext.new()
	context.help_enabled = true if properties == null else properties.help_enabled
	context.error_detail = false if properties == null else properties.error_detail
	return context


func _mapper(container: IOCContainer) -> FieldMapper:
	var field_mapper := mapper
	if field_mapper == null and container != null:
		field_mapper = container.resolve(_global("FieldMapper")) as FieldMapper
	return field_mapper


func _finish(result: CliResult, context: CliContext) -> void:
	if result == null:
		return
	# parse_and_run / invoke already echo via CliResult.apply_to when messages are new.
	if context != null and result.echo and not result.message.is_empty():
		var already := false
		for item in context.messages:
			if String(item) == result.message:
				already = true
				break
		if not already:
			result.apply_to(context)
	# Console frontend never allows quit; argv still honors quit_after_command.
	if context != null and context.frontend == CliContext.Frontend.CONSOLE:
		return
	var should_quit := result.should_quit
	if properties != null and not properties.quit_after_command:
		should_quit = false
	if should_quit and context != null:
		context.quit(result.code)


func _global(type_name: String) -> GDScript:
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == type_name:
			return load(String(entry.get("path", ""))) as GDScript
	return null
