@McpServer(name="godot-paint", version="0.1.0", description="MS Paint clone test app")
class_name PaintMcp
extends RefCounted

## Separate MCP host (M5). Atomic paint ops for agents / McpTestClient.

@Inject var document: PaintDocument
@Inject var colors: PaintColorState
@Inject var tools: PaintToolState
@Inject var brushes: PaintBrushCatalog
@Inject var strokes: PaintStrokeEngine
@Inject var shapes: PaintShapeEditor
@Inject var undo: PaintUndoStack
@Inject var compositor: PaintCompositor


@McpTool(name="paint_info", description="Canvas size, layer count, active tool")
func paint_info() -> Dictionary:
	return {
		"width": document.size.x if document else 0,
		"height": document.size.y if document else 0,
		"layers": document.layers.size() if document else 0,
		"active_layer": document.active_layer_id if document else "",
		"tool": tools.tool_name() if tools else "",
		"brush_size": tools.brush_size if tools else 0,
		"color1": _color_dict(colors.color1) if colors else {},
		"color2": _color_dict(colors.color2) if colors else {},
	}


@McpTool(name="set_color", description="Set color1 or color2")
func set_color(
	@McpParam(description="color1 or color2") which: String,
	r: float,
	g: float,
	b: float,
	a: float = 1.0,
) -> Dictionary:
	if colors == null:
		return {"ok": false, "error": "no colors"}
	var c := Color(r, g, b, a)
	match which.to_lower():
		"color2", "2", "bg":
			colors.set_color2(c)
		_:
			colors.set_color1(c)
	if shapes != null:
		shapes.sync_colors_from_state()
	return {"ok": true}


@McpTool(name="new_layer", description="Add a content layer")
func new_layer(name: String = "Layer") -> Dictionary:
	if document == null:
		return {"ok": false, "error": "no document"}
	var id := document.add_layer(name)
	return {"ok": true, "id": id}


@McpTool(name="set_layer_opacity", description="Set layer opacity 0..1")
func set_layer_opacity(layer_id: String, opacity: float) -> Dictionary:
	if document == null:
		return {"ok": false, "error": "no document"}
	var ok := document.set_layer_opacity(layer_id, opacity)
	return {"ok": ok}


@McpTool(name="stamp_brush", description="Single brush stamp at pixel")
func stamp_brush(x: int, y: int, brush_id: String = "", use_color2: bool = false) -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	var ok := strokes.stamp_once(Vector2i(x, y), brush_id, use_color2)
	return {"ok": ok}


@McpTool(name="stroke_line", description="Draw a line with pencil/brush/eraser")
func stroke_line(x0: int, y0: int, x1: int, y1: int, tool: String = "pencil") -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	var ok := strokes.stroke_line(x0, y0, x1, y1, tool, false)
	return {"ok": ok}


@McpTool(name="flood_fill", description="Flood fill at pixel on active layer")
func flood_fill(x: int, y: int, use_color2: bool = false) -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	var ok := strokes.flood_fill(x, y, use_color2)
	return {"ok": ok}


@McpTool(name="add_shape", description="Add line/rect/ellipse/rounded_rect; commit optional")
func add_shape(kind: String, x0: int, y0: int, x1: int, y1: int, commit: bool = true) -> Dictionary:
	if shapes == null:
		return {"ok": false, "error": "no shapes"}
	return shapes.add_shape(kind, x0, y0, x1, y1, commit)


@McpTool(name="undo", description="Undo last paint command")
func undo_tool() -> Dictionary:
	if undo == null:
		return {"ok": false}
	return {"ok": undo.undo()}


@McpTool(name="redo", description="Redo last undone command")
func redo_tool() -> Dictionary:
	if undo == null:
		return {"ok": false}
	return {"ok": undo.redo()}


@McpTool(name="load_brush_png", description="Load a PNG brush stamp by path")
func load_brush_png(path: String) -> Dictionary:
	if brushes == null:
		return {"ok": false, "error": "no brushes"}
	var id := brushes.load_png(path)
	if id.is_empty():
		return {"ok": false, "error": "load failed"}
	if tools != null:
		tools.set_brush_id(id)
	return {"ok": true, "brush_id": id}


@McpTool(name="save_png", description="Save flattened PNG to path")
func save_png(path: String = "user://paint_export.png") -> Dictionary:
	if compositor == null:
		return {"ok": false, "error": "no compositor"}
	var err := compositor.save_png(path)
	return {"ok": err == OK, "path": path, "error": error_string(err) if err != OK else ""}


func _color_dict(c: Color) -> Dictionary:
	return {"r": c.r, "g": c.g, "b": c.b, "a": c.a}
