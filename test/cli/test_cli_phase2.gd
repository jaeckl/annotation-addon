extends GutTest


func test_nested_group_path_registers_three_segments() -> void:
	var registry := CommandRegistry.new()
	var count := CommandCompiler.new().register_host(registry, NestedCommands, NestedCommands.new())
	assert_eq(count, 2)
	var resolved := registry.resolve(PackedStringArray(["admin", "user", "show"]))
	var node := resolved.get("node") as CommandNode
	assert_not_null(node)
	assert_true(node.is_leaf())
	assert_eq(node.path, PackedStringArray(["admin", "user", "show"]))


func test_method_path_segments_nest_under_class_group() -> void:
	var registry := CommandRegistry.new()
	CommandCompiler.new().register_host(registry, DeepLeafCommands, DeepLeafCommands.new())
	var resolved := registry.resolve(PackedStringArray(["ops", "db", "migrate"]))
	var node := resolved.get("node") as CommandNode
	assert_not_null(node)
	assert_true(node.is_leaf())


func test_nested_invoke() -> void:
	var registry := CommandRegistry.new()
	var host := NestedCommands.new()
	CommandCompiler.new().register_host(registry, NestedCommands, host)
	var result := ArgvParser.new().parse_and_run(registry, PackedStringArray(["admin", "user", "show", "u1"]))
	assert_eq(result.code, 0)
	assert_eq(host.last_id, "u1")


func test_cli_result_echoes_message() -> void:
	var registry := CommandRegistry.new()
	var host := DeepLeafCommands.new()
	CommandCompiler.new().register_host(registry, DeepLeafCommands, host)
	var context := CliContext.new()
	var result := ArgvParser.new().parse_and_run(registry, PackedStringArray(["ops", "db", "migrate"]), context)
	assert_eq(result.code, 0)
	assert_true(host.ran)
	assert_eq(result.message, "migrated")
	assert_true(context.messages.has("migrated") or "\n".join(context.messages).find("migrated") != -1)


func test_style_a_trim_and_not_empty() -> void:
	var registry := CommandRegistry.new()
	var host := PreparedCommands.new()
	CommandCompiler.new().register_host(registry, PreparedCommands, host)
	var ok := ArgvParser.new().parse_and_run(registry, PackedStringArray(["prep", "greet", "  Ada  "]))
	assert_eq(ok.code, 0)
	assert_eq(host.last_name, "Ada")
	var bad := ArgvParser.new().parse_and_run(registry, PackedStringArray(["prep", "greet", "   "]))
	assert_eq(bad.code, 2)
	assert_true(bad.message.find("must not be empty") != -1)


func test_style_b_trim_and_not_empty() -> void:
	var registry := CommandRegistry.new()
	var host := PreparedDtoCommands.new()
	CommandCompiler.new().register_host(registry, PreparedDtoCommands, host)
	var ok := ArgvParser.new().parse_and_run(registry, PackedStringArray(["prep-dto", "make", "  Launch  "]), CliContext.new(), FieldMapper.new())
	assert_eq(ok.code, 0)
	assert_not_null(host.last)
	assert_eq(host.last.title, "Launch")
	var bad := ArgvParser.new().parse_and_run(registry, PackedStringArray(["prep-dto", "make", ""]), CliContext.new(), FieldMapper.new())
	assert_eq(bad.code, 2)


func test_varargs_arity() -> void:
	var registry := CommandRegistry.new()
	var host := ArityCommands.new()
	CommandCompiler.new().register_host(registry, ArityCommands, host)
	var result := ArgvParser.new().parse_and_run(registry, PackedStringArray(["tags", "add", "a", "b", "c", "--note", "hi"]))
	assert_eq(result.code, 0)
	assert_eq(host.last_tags, PackedStringArray(["a", "b", "c"]))
	assert_eq(host.last_note, "hi")


func test_optional_option_arity() -> void:
	var registry := CommandRegistry.new()
	var host := ArityCommands.new()
	CommandCompiler.new().register_host(registry, ArityCommands, host)
	var result := ArgvParser.new().parse_and_run(registry, PackedStringArray(["tags", "add", "one"]))
	assert_eq(result.code, 0)
	assert_eq(host.last_tags, PackedStringArray(["one"]))
	assert_eq(host.last_note, "")


func test_missing_varargs_fails() -> void:
	var registry := CommandRegistry.new()
	CommandCompiler.new().register_host(registry, ArityCommands, ArityCommands.new())
	var result := ArgvParser.new().parse_and_run(registry, PackedStringArray(["tags", "add"]))
	assert_eq(result.code, 2)
	assert_true(result.message.find("missing argument") != -1)


func test_split_path_helper() -> void:
	assert_eq(CliNames.split_path("admin/user"), PackedStringArray(["admin", "user"]))
	assert_eq(CliNames.split_path("db migrate"), PackedStringArray(["db", "migrate"]))
