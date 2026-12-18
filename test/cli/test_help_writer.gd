extends GutTest


func test_leaf_help_lists_arguments_and_options() -> void:
	var registry := CommandRegistry.new()
	CommandCompiler.new().register_host(registry, SaveCommands, SaveCommands.new())
	var node := registry.resolve(PackedStringArray(["save", "write"])).get("node") as CommandNode
	var text := HelpWriter.render(node)
	assert_true(text.find("Usage:") != -1)
	assert_true(text.find("slot") != -1)
	assert_true(text.find("--force") != -1)
	assert_true(text.find("--help") != -1)
	assert_true(text.find("WriteSlotArgs") == -1)


func test_group_help_lists_children() -> void:
	var registry := CommandRegistry.new()
	CommandCompiler.new().register_host(registry, SaveCommands, SaveCommands.new())
	var node := registry.resolve(PackedStringArray(["save"])).get("node") as CommandNode
	var text := HelpWriter.render(node)
	assert_true(text.find("list") != -1)
	assert_true(text.find("write") != -1)
