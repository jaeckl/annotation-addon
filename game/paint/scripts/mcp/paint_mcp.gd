@McpServer(name="godot-paint", version="0.1.0", description="MS Paint clone test app")
class_name PaintMcp
extends RefCounted

## Separate MCP host (M5). Thin — delegates to PaintRemoteOps (shared with REST).

@Inject var ops: PaintRemoteOps


@McpTool(name="paint_info", description="Canvas size, layer count, active tool")
func paint_info() -> Dictionary:
	return ops.paint_info() if ops else {"ok": false, "error": "no ops"}


@McpTool(name="set_color", description="Set color1 or color2")
func set_color(
	@McpParam(description="color1 or color2") which: String,
	r: float,
	g: float,
	b: float,
	a: float = 1.0,
) -> Dictionary:
	return ops.set_color(which, r, g, b, a) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="new_layer", description="Add a content layer")
func new_layer(name: String = "Layer") -> Dictionary:
	return ops.new_layer(name) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="set_layer_opacity", description="Set layer opacity 0..1")
func set_layer_opacity(layer_id: String, opacity: float) -> Dictionary:
	return ops.set_layer_opacity(layer_id, opacity) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="stamp_brush", description="Single brush stamp at pixel")
func stamp_brush(x: int, y: int, brush_id: String = "", use_color2: bool = false) -> Dictionary:
	return ops.stamp_brush(x, y, brush_id, use_color2) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="stroke_line", description="Draw a line with pencil/brush/eraser")
func stroke_line(x0: int, y0: int, x1: int, y1: int, tool: String = "pencil") -> Dictionary:
	return ops.stroke_line(x0, y0, x1, y1, tool) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="flood_fill", description="Flood fill at pixel on active layer")
func flood_fill(x: int, y: int, use_color2: bool = false) -> Dictionary:
	return ops.flood_fill(x, y, use_color2) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="add_shape", description="Add line/rect/ellipse/rounded_rect; commit optional")
func add_shape(kind: String, x0: int, y0: int, x1: int, y1: int, commit: bool = true) -> Dictionary:
	return ops.add_shape(kind, x0, y0, x1, y1, commit) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="undo", description="Undo last paint command")
func undo_tool() -> Dictionary:
	return ops.undo_op() if ops else {"ok": false}


@McpTool(name="redo", description="Redo last undone command")
func redo_tool() -> Dictionary:
	return ops.redo_op() if ops else {"ok": false}


@McpTool(name="load_brush_png", description="Load a PNG brush stamp by path")
func load_brush_png(path: String) -> Dictionary:
	return ops.load_brush_png(path) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="save_png", description="Save flattened PNG to path")
func save_png(path: String = "user://paint_export.png") -> Dictionary:
	return ops.save_png(path) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="canvas_png", description="Merged visible layers as one PNG (base64)")
func canvas_png() -> Dictionary:
	return ops.canvas_png() if ops else {"ok": false, "error": "no ops"}
