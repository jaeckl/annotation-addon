class_name CliApplication
extends RefCounted

## Runs argv commands after IoC discover. Empty user args leave the game running.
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
	var context := CliContext.new()
	context.frontend = CliContext.Frontend.ARGV
	context.allow_quit = allow_quit and properties != null and properties.quit_after_command
	context.help_enabled = true if properties == null else properties.help_enabled
	context.error_detail = false if properties == null else properties.error_detail
	if tokens.is_empty():
		if properties != null and properties.require_command:
			var missing := CliResult.fail(2, "Cli: missing command.")
			context.print_err(missing.message)
			_finish(missing, context)
			last_result = missing
			return missing
		last_result = null
		return null
	var field_mapper := mapper
	if field_mapper == null and container != null:
		field_mapper = container.resolve(_global("FieldMapper")) as FieldMapper
	var parser := ArgvParser.new()
	var result := parser.parse_and_run(registry, tokens, context, field_mapper)
	_finish(result, context)
	last_result = result
	return result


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
