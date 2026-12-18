extends GutTest


func test_register_lists_tools_with_schema() -> void:
	var registry := McpRegistry.new()
	var host := GameMcp.new()
	var count := McpCompiler.new().register_host(registry, GameMcp, host)
	assert_eq(count, 3)
	var tools := registry.tool_descriptors()
	assert_eq(tools.size(), 3)
	var write_slot: Dictionary = {}
	for item in tools:
		var tool: Dictionary = item
		if String(tool.get("name", "")) == "write_slot":
			write_slot = tool
	assert_false(write_slot.is_empty())
	assert_eq(String(write_slot.get("description", "")), "Write a save slot")
	var schema: Dictionary = write_slot.get("inputSchema", {})
	var props: Dictionary = schema.get("properties", {})
	assert_true(props.has("slot"))
	assert_true(props.has("force"))
	var slot_prop: Dictionary = props.get("slot", {})
	assert_eq(String(slot_prop.get("type", "")), "string")
	assert_eq(String(slot_prop.get("description", "")), "Slot id")
	var required = schema.get("required", [])
	assert_true(required.has("slot"))
	assert_false(required.has("force"))


func test_tools_list_and_call_via_client() -> void:
	var registry := McpRegistry.new()
	var host := GameMcp.new()
	McpCompiler.new().register_host(registry, GameMcp, host)
	var session := McpSession.new(registry)
	var client := McpTestClient.new(session, self)
	client.initialize().expect_ok()
	var init_body := client.result()
	assert_eq(String(init_body.get("protocolVersion", "")), McpSession.PROTOCOL_VERSION)
	var server_info: Dictionary = init_body.get("serverInfo", {})
	assert_eq(String(server_info.get("name", "")), "game-mcp")
	client.list_tools().expect_ok()
	assert_eq(client.tools().size(), 3)
	client.call_tool("write_slot", {"slot": "demo", "force": true}).expect_tool_ok()
	assert_eq(host.last_slot, "demo")
	assert_true(host.last_force)
	var parsed: Variant = JSON.parse_string(client.content_text())
	assert_typeof(parsed, TYPE_DICTIONARY)
	assert_eq(String(parsed.get("slot", "")), "demo")


func test_call_missing_required_is_tool_error() -> void:
	var registry := McpRegistry.new()
	McpCompiler.new().register_host(registry, GameMcp, GameMcp.new())
	var client := McpTestClient.new(McpSession.new(registry), self)
	client.initialize()
	client.call_tool("write_slot", {}).expect_tool_error_contains("missing argument")


func test_unknown_tool_is_tool_error() -> void:
	var registry := McpRegistry.new()
	McpCompiler.new().register_host(registry, GameMcp, GameMcp.new())
	var client := McpTestClient.new(McpSession.new(registry), self)
	client.initialize()
	client.call_tool("nope", {}).expect_tool_error_contains("unknown tool")


func test_exchange_escape_hatch_omitted_from_schema() -> void:
	var registry := McpRegistry.new()
	var host := GameMcp.new()
	McpCompiler.new().register_host(registry, GameMcp, host)
	var row := registry.get_tool("echo")
	assert_not_null(row)
	var props: Dictionary = row.input_schema.get("properties", {})
	assert_true(props.has("message"))
	assert_false(props.has("exchange"))
	var client := McpTestClient.new(McpSession.new(registry), self)
	client.call_tool("echo", {"message": "hi"}).expect_tool_ok()
	assert_eq(client.content_text(), "hi")
	assert_not_null(host.last_exchange)
	assert_eq(host.last_exchange.tool_name, "echo")


func test_await_tool_rejected() -> void:
	var registry := McpRegistry.new()
	var count := McpCompiler.new().register_host(registry, AwaitMcp, AwaitMcp.new())
	assert_eq(count, 0)
	assert_push_error("Mcp: AwaitMcp.ping cannot await.")


func test_stdio_feed_roundtrip() -> void:
	var registry := McpRegistry.new()
	McpCompiler.new().register_host(registry, GameMcp, GameMcp.new())
	var session := McpSession.new(registry)
	var transport := StdioTransport.new()
	transport.use_os_stdio = false
	session.attach(transport)
	transport.start()
	var request := JSON.stringify({
		"jsonrpc": "2.0",
		"id": 1,
		"method": "tools/list",
		"params": {},
	})
	var response := session.handle_message(JSON.parse_string(request))
	assert_eq(String(response.get("jsonrpc", "")), "2.0")
	var result: Dictionary = response.get("result", {})
	assert_eq((result.get("tools", []) as Array).size(), 3)
	transport.feed_line(request)
	transport.poll()
