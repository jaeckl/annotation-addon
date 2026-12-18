extends GutTest


func test_client_runs_style_a_and_asserts() -> void:
	var registry := CommandRegistry.new()
	var host := SaveCommands.new()
	CommandCompiler.new().register_host(registry, SaveCommands, host)
	var client := CliTestClient.new(registry, FieldMapper.new(), self)
	client.args(PackedStringArray(["save", "write", "demo", "-f"])).expect_ok()
	assert_eq(host.last_slot, "demo")
	assert_true(host.last_force)


func test_client_captures_errors() -> void:
	var registry := CommandRegistry.new()
	CommandCompiler.new().register_host(registry, SaveCommands, SaveCommands.new())
	var client := CliTestClient.new(registry, null, self)
	client.args(PackedStringArray(["nope"])).expect_code(2).expect_message_contains("unknown command")
