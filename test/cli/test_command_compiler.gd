extends GutTest


func test_style_a_host_registers_leaves() -> void:
	var registry := CommandRegistry.new()
	var host := SaveCommands.new()
	var count := CommandCompiler.new().register_host(registry, SaveCommands, host)
	assert_eq(count, 2)
	var resolved := registry.resolve(PackedStringArray(["save", "write"]))
	var node := resolved.get("node") as CommandNode
	assert_not_null(node)
	assert_true(node.is_leaf())
	assert_eq(node.bind_plan.style, BindPlan.STYLE_A)
	assert_gt(node.bind_plan.slots.size(), 0)


func test_style_b_host_registers_dto_plan() -> void:
	var registry := CommandRegistry.new()
	var host := DtoCommands.new()
	var count := CommandCompiler.new().register_host(registry, DtoCommands, host)
	assert_eq(count, 1)
	var resolved := registry.resolve(PackedStringArray(["dto", "write"]))
	var node := resolved.get("node") as CommandNode
	assert_not_null(node)
	assert_eq(node.bind_plan.style, BindPlan.STYLE_B)
	assert_eq(node.bind_plan.dto_script, WriteSlotArgs)


func test_node_host_is_rejected() -> void:
	var registry := CommandRegistry.new()
	var host: NodeCommands = autofree(NodeCommands.new())
	var count := CommandCompiler.new().register_host(registry, NodeCommands, host)
	assert_eq(count, 0)
	assert_push_error("Cli: NodeCommands is a Node")


func test_unmarked_parameter_is_rejected() -> void:
	var plan := CommandCompiler.new().build_plan(UnmarkedCommands, &"ping")
	assert_null(plan)
	assert_push_error("Cli: UnmarkedCommands.ping parameter id has no bind mark")


func test_await_handler_is_rejected() -> void:
	var registry := CommandRegistry.new()
	var count := CommandCompiler.new().register_host(registry, AwaitCommands, AwaitCommands.new())
	assert_eq(count, 0)
	assert_push_error("Cli: AwaitCommands.ping cannot await")


func test_mixed_bind_styles_are_rejected() -> void:
	var plan := CommandCompiler.new().build_plan(MixCommands, &"write_slot")
	assert_null(plan)
	assert_push_error("Cli: MixCommands.write_slot cannot mix Style A and Style B")
