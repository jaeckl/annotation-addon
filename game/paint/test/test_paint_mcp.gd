extends GutTest


func _wired_host() -> PaintMcp:
	var doc := PaintDocument.new()
	doc.new_document(64, 48)
	var colors := PaintColorState.new()
	var tools := PaintToolState.new()
	tools.brush_size = 3
	var brushes := PaintBrushCatalog.new()
	brushes.boot()
	var undo := PaintUndoStack.new()
	undo.document = doc
	var strokes := PaintStrokeEngine.new()
	strokes.document = doc
	strokes.colors = colors
	strokes.tools = tools
	strokes.brushes = brushes
	strokes.undo = undo
	var shapes := PaintShapeEditor.new()
	shapes.document = doc
	shapes.colors = colors
	shapes.tools = tools
	shapes.undo = undo
	var comp := PaintCompositor.new()
	comp.document = doc
	comp.recomposite()
	var host := PaintMcp.new()
	host.document = doc
	host.colors = colors
	host.tools = tools
	host.brushes = brushes
	host.strokes = strokes
	host.shapes = shapes
	host.undo = undo
	host.compositor = comp
	return host


func test_paint_mcp_registers_tools() -> void:
	var registry := McpRegistry.new()
	var host := _wired_host()
	var count := McpCompiler.new().register_host(registry, PaintMcp, host)
	assert_gte(count, 8)
	var names: Array = []
	for item in registry.tool_descriptors():
		names.append(String(item.get("name", "")))
	assert_true(names.has("paint_info"))
	assert_true(names.has("stamp_brush"))
	assert_true(names.has("add_shape"))
	assert_true(names.has("undo"))


func test_paint_mcp_client_ops() -> void:
	var host := _wired_host()
	var registry := McpRegistry.new()
	McpCompiler.new().register_host(registry, PaintMcp, host)
	var client := McpTestClient.new(McpSession.new(registry), self)
	client.initialize().expect_ok()
	var info_body := client.result()
	var server_info: Dictionary = info_body.get("serverInfo", {})
	assert_eq(String(server_info.get("name", "")), "godot-paint")
	client.list_tools().expect_ok()
	assert_gte(client.tools().size(), 8)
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
