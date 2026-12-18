extends GutTest

var box: IOCContainer


func before_each() -> void:
	ProjectSettings.set_setting("mcp/enabled", false)
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Mcp:") == -1:
			err.handled = true


func after_each() -> void:
	if box != null:
		box.shutdown()
	box = null
	ProjectSettings.set_setting("mcp/enabled", null)
	ProjectSettings.set_setting("mcp/server_name", null)


func test_mcp_server_is_eager_product_without_component() -> void:
	var host := box.resolve(GameMcp) as GameMcp
	assert_not_null(host)
	var registry := box.resolve(McpRegistry) as McpRegistry
	assert_not_null(registry)
	assert_not_null(registry.get_tool("list_slots"))
	assert_not_null(registry.get_tool("write_slot"))


func test_lazy_mcp_server_is_rejected() -> void:
	box.shutdown()
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Mcp: LazyMcp is @Lazy") == -1:
			err.handled = true
	assert_push_error("Mcp: LazyMcp is @Lazy")
	var found := false
	for item in box.definitions:
		var definition := item as ComponentDefinition
		if definition != null and definition.type == LazyMcp:
			found = true
	assert_false(found, "a lazy MCP server is not registered")


func test_mcp_properties_defaults() -> void:
	var props := box.resolve(McpProperties) as McpProperties
	assert_not_null(props)
	assert_false(props.enabled)
	assert_eq(props.server_name, "godot")


func test_session_lists_and_calls_registered_tools() -> void:
	var session := box.resolve(McpSession) as McpSession
	assert_not_null(session)
	var host := box.resolve(GameMcp) as GameMcp
	var client := McpTestClient.new(session, self)
	client.initialize().list_tools().expect_ok()
	assert_true(client.tools().size() >= 3)
	client.call_tool("list_slots", {}).expect_tool_ok()
	var parsed: Variant = JSON.parse_string(client.content_text())
	assert_eq(typeof(parsed), TYPE_DICTIONARY)
	client.call_tool("write_slot", {"slot": "ioc"}).expect_tool_ok()
	assert_eq(host.last_slot, "ioc")
	assert_false(host.last_force)


func test_application_absent_when_disabled() -> void:
	var app := box.resolve(McpApplication) as McpApplication
	assert_null(app)
	assert_push_error("IOC: no component for McpApplication")
