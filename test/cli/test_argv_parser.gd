extends GutTest

var registry: CommandRegistry
var save_host: SaveCommands
var dto_host: DtoCommands
var greet_host: GreetCommands


func before_each() -> void:
	registry = CommandRegistry.new()
	save_host = SaveCommands.new()
	dto_host = DtoCommands.new()
	greet_host = GreetCommands.new()
	var compiler := CommandCompiler.new()
	compiler.register_host(registry, SaveCommands, save_host)
	compiler.register_host(registry, DtoCommands, dto_host)
	compiler.register_host(registry, GreetCommands, greet_host)


func test_style_a_parse_and_invoke() -> void:
	var parser := ArgvParser.new()
	var context := CliContext.new()
	context.allow_quit = false
	var result := parser.parse_and_run(registry, PackedStringArray(["save", "write", "demo", "--force"]), context)
	assert_eq(result.code, 0)
	assert_eq(save_host.last_slot, "demo")
	assert_true(save_host.last_force)


func test_style_a_short_flag() -> void:
	var parser := ArgvParser.new()
	var result := parser.parse_and_run(registry, PackedStringArray(["save", "write", "slot-1", "-f"]))
	assert_eq(result.code, 0)
	assert_eq(save_host.last_slot, "slot-1")
	assert_true(save_host.last_force)


func test_style_b_parse_and_invoke() -> void:
	var parser := ArgvParser.new()
	var result := parser.parse_and_run(registry, PackedStringArray(["dto", "write", "omega", "-f"]), CliContext.new(), FieldMapper.new())
	assert_eq(result.code, 0)
	assert_not_null(dto_host.last)
	assert_eq(dto_host.last.slot, "omega")
	assert_true(dto_host.last.force)


func test_help_for_leaf() -> void:
	var parser := ArgvParser.new()
	var context := CliContext.new()
	var parsed := parser.parse(registry, PackedStringArray(["save", "write", "--help"]), context)
	assert_true(parsed["ok"])
	assert_true(parsed["show_help"])
	var result := parser.invoke(parsed)
	assert_eq(result.code, 0)
	assert_gt(context.messages.size(), 0)
	assert_true(String(context.messages[0]).find("Usage:") != -1)


func test_root_help_lists_commands() -> void:
	var text := HelpWriter.render(registry.root)
	assert_true(text.find("save") != -1)
	assert_true(text.find("dto") != -1)


func test_unknown_command() -> void:
	var parser := ArgvParser.new()
	var context := CliContext.new()
	var result := parser.parse_and_run(registry, PackedStringArray(["nope"]), context)
	assert_eq(result.code, 2)
	assert_true(result.message.find("unknown command") != -1)


func test_unknown_option() -> void:
	var parser := ArgvParser.new()
	var result := parser.parse_and_run(registry, PackedStringArray(["save", "write", "x", "--wat"]))
	assert_eq(result.code, 2)
	assert_true(result.message.find("unknown option") != -1)


func test_missing_required_argument() -> void:
	var parser := ArgvParser.new()
	var result := parser.parse_and_run(registry, PackedStringArray(["save", "write"]))
	assert_eq(result.code, 2)
	assert_true(result.message.find("missing argument") != -1)


func test_bad_int_option() -> void:
	var parser := ArgvParser.new()
	var result := parser.parse_and_run(registry, PackedStringArray(["greet", "hello", "Ada", "--times", "nope"]), CliContext.new(), FieldMapper.new())
	assert_eq(result.code, 2)
	assert_push_error("Map: nope is not an int.")


func test_cli_context_is_injected() -> void:
	var parser := ArgvParser.new()
	var context := CliContext.new()
	var result := parser.parse_and_run(registry, PackedStringArray(["greet", "hello", "Bea", "--times", "2"]), context, FieldMapper.new())
	assert_eq(result.code, 0)
	assert_eq(greet_host.last_name, "Bea")
	assert_eq(greet_host.last_times, 2)
	assert_gt(context.messages.size(), 0)
