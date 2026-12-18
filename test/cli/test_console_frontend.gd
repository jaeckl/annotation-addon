extends GutTest

var registry: CommandRegistry
var save_host: SaveCommands
var greet_host: GreetCommands


func before_each() -> void:
	registry = CommandRegistry.new()
	save_host = SaveCommands.new()
	greet_host = GreetCommands.new()
	var compiler := CommandCompiler.new()
	compiler.register_host(registry, SaveCommands, save_host)
	compiler.register_host(registry, GreetCommands, greet_host)


func test_console_frontend_no_quit_policy() -> void:
	var frontend := ConsoleFrontend.new("save list")
	var context := CliContext.new()
	context.allow_quit = true
	frontend.apply_policy(context)
	assert_eq(context.frontend, CliContext.Frontend.CONSOLE)
	assert_false(context.allow_quit)


func test_registry_invoke_line_runs_command() -> void:
	var context := CliContext.new()
	var result := registry.invoke_line("save write demo --force", context)
	assert_eq(result.code, 0)
	assert_eq(context.frontend, CliContext.Frontend.CONSOLE)
	assert_false(context.allow_quit)
	assert_false(context.quit_requested)
	assert_eq(save_host.last_slot, "demo")
	assert_true(save_host.last_force)


func test_registry_invoke_line_quoted_argument() -> void:
	var context := CliContext.new()
	var result := registry.invoke_line('greet hello "Ada Lovelace" --times 2', context, FieldMapper.new())
	assert_eq(result.code, 0)
	assert_eq(greet_host.last_name, "Ada Lovelace")
	assert_eq(greet_host.last_times, 2)
	assert_eq(context.frontend, CliContext.Frontend.CONSOLE)


func test_registry_invoke_with_argv_frontend() -> void:
	var context := CliContext.new()
	var frontend := ArgvFrontend.new(PackedStringArray(["save", "list"]), true)
	var result := registry.invoke_with(frontend, context)
	assert_eq(result.code, 0)
	assert_eq(context.frontend, CliContext.Frontend.ARGV)
	assert_true(context.allow_quit)
	assert_eq(save_host.listed.size(), 2)


func test_output_sink_receives_messages() -> void:
	var captured: PackedStringArray = PackedStringArray()
	var sink := func(text: String) -> void:
		captured.append(text)
	var frontend := ConsoleFrontend.new("greet hello Bea", sink, sink)
	var context := CliContext.new()
	var result := registry.invoke_with(frontend, context, FieldMapper.new())
	assert_eq(result.code, 0)
	assert_eq(greet_host.last_times, 1)
	assert_gt(captured.size(), 0)
	assert_true(String(captured[0]).find("hello Bea") != -1)


func test_optional_option_uses_gdscript_default() -> void:
	var context := CliContext.new()
	var result := registry.invoke_line("greet hello Bea", context, FieldMapper.new())
	assert_eq(result.code, 0)
	assert_eq(greet_host.last_name, "Bea")
	assert_eq(greet_host.last_times, 1)


func test_unclosed_quote_does_not_invoke() -> void:
	var context := CliContext.new()
	var result := registry.invoke_line('save write "demo', context)
	assert_eq(result.code, 2)
	assert_true(result.message.find("unclosed quote") != -1)
	assert_eq(save_host.last_slot, "")


func test_console_never_quits_even_when_result_wants_quit() -> void:
	var context := CliContext.new()
	# CliResult defaults should_quit true; console policy blocks process exit.
	var result := registry.invoke_line("save list", context)
	assert_eq(result.code, 0)
	assert_true(result.should_quit)
	assert_false(context.allow_quit)
	assert_false(context.quit_requested)
