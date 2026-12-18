extends GutTest


func test_paint_mcp_registers_tools() -> void:
	var registry := McpRegistry.new()
	var host := PaintMcp.new()
	host.ops = PaintOpsTestHelper.make_ops()
	var count := McpCompiler.new().register_host(registry, PaintMcp, host)
	assert_gte(count, 9)
	var names: Array = []
	for item in registry.tool_descriptors():
		names.append(String(item.get("name", "")))
	assert_true(names.has("paint_info"))
	assert_true(names.has("stamp_brush"))
	assert_true(names.has("add_shape"))
	assert_true(names.has("undo"))
	assert_true(names.has("canvas_png"))


func test_paint_mcp_client_ops() -> void:
	var host := PaintMcp.new()
	host.ops = PaintOpsTestHelper.make_ops()
	var registry := McpRegistry.new()
	McpCompiler.new().register_host(registry, PaintMcp, host)
	var client := McpTestClient.new(McpSession.new(registry), self)
	client.initialize().expect_ok()
	var info_body := client.result()
	var server_info: Dictionary = info_body.get("serverInfo", {})
	assert_eq(String(server_info.get("name", "")), "godot-paint")
	client.list_tools().expect_ok()
	assert_gte(client.tools().size(), 9)
	client.call_tool("set_color", {"which": "color1", "r": 1.0, "g": 0.0, "b": 0.0, "a": 1.0}).expect_tool_ok()
	client.call_tool("new_layer", {"name": "Agent"}).expect_tool_ok()
	client.call_tool("stamp_brush", {"x": 10, "y": 10}).expect_tool_ok()
	client.call_tool("stroke_line", {"x0": 0, "y0": 0, "x1": 20, "y1": 0, "tool": "pencil"}).expect_tool_ok()
	client.call_tool("add_shape", {"kind": "rect", "x0": 2, "y0": 2, "x1": 12, "y1": 12, "commit": true}).expect_tool_ok()
	client.call_tool("undo", {}).expect_tool_ok()
	client.call_tool("paint_info", {}).expect_tool_ok()
	var parsed: Variant = JSON.parse_string(client.content_text())
	assert_typeof(parsed, TYPE_DICTIONARY)
	assert_eq(int(parsed.get("width", 0)), 64)


func test_paint_mcp_canvas_png_merged() -> void:
	var host := PaintMcp.new()
	host.ops = PaintOpsTestHelper.make_ops(32, 24)
	host.ops.colors.color1 = Color.RED
	host.ops.stamp_brush(8, 8)
	var registry := McpRegistry.new()
	McpCompiler.new().register_host(registry, PaintMcp, host)
	var client := McpTestClient.new(McpSession.new(registry), self)
	client.initialize()
	client.call_tool("canvas_png", {}).expect_tool_ok()
	## Vision-ready: first block is MCP image content.
	var image := client.content_image()
	assert_false(image.is_empty())
	assert_eq(String(image.get("type", "")), "image")
	assert_eq(String(image.get("mimeType", "")), "image/png")
	var b64 := String(image.get("data", ""))
	assert_gt(b64.length(), 32)
	var bytes := Marshalls.base64_to_raw(b64)
	assert_gt(bytes.size(), 8)
	assert_eq(bytes[0], 0x89)
	assert_eq(bytes[1], 0x50)
	assert_eq(bytes[2], 0x4E)
	assert_eq(bytes[3], 0x47)
	## Slim text metadata alongside (no duplicated base64).
	var parsed: Variant = JSON.parse_string(client.content_text())
	assert_typeof(parsed, TYPE_DICTIONARY)
	assert_true(bool(parsed.get("ok", false)))
	assert_eq(int(parsed.get("width", 0)), 32)
	assert_eq(int(parsed.get("height", 0)), 24)
	assert_eq(String(parsed.get("mime", "")), "image/png")
	assert_false(parsed.has("png_base64"))
	assert_false(parsed.has("data"))
