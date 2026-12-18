@Component
@Eager
class_name PaintRemoteOps
extends RefCounted

## Shared paint ops for MCP + REST. Controllers stay thin; logic lives here.

@Inject var document: PaintDocument
@Inject var colors: PaintColorState
@Inject var tools: PaintToolState
@Inject var brushes: PaintBrushCatalog
@Inject var strokes: PaintStrokeEngine
@Inject var shapes: PaintShapeEditor
@Inject var undo: PaintUndoStack
@Inject var compositor: PaintCompositor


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


func set_color(which: String, r: float, g: float, b: float, a: float = 1.0) -> Dictionary:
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


func new_layer(layer_name: String = "Layer") -> Dictionary:
	if document == null:
		return {"ok": false, "error": "no document"}
	var id := document.add_layer(layer_name)
	return {"ok": true, "id": id}


func set_layer_opacity(layer_id: String, opacity: float) -> Dictionary:
	if document == null:
		return {"ok": false, "error": "no document"}
	return {"ok": document.set_layer_opacity(layer_id, opacity)}


func stamp_brush(x: int, y: int, brush_id: String = "", use_color2: bool = false) -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	return {"ok": strokes.stamp_once(Vector2i(x, y), brush_id, use_color2)}


func stroke_line(x0: int, y0: int, x1: int, y1: int, tool: String = "pencil") -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	return {"ok": strokes.stroke_line(x0, y0, x1, y1, tool, false)}


func flood_fill(x: int, y: int, use_color2: bool = false) -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	return {"ok": strokes.flood_fill(x, y, use_color2)}


func add_shape(kind: String, x0: int, y0: int, x1: int, y1: int, commit: bool = true) -> Dictionary:
	if shapes == null:
		return {"ok": false, "error": "no shapes"}
	return shapes.add_shape(kind, x0, y0, x1, y1, commit)


func undo_op() -> Dictionary:
	if undo == null:
		return {"ok": false}
	return {"ok": undo.undo()}


func redo_op() -> Dictionary:
	if undo == null:
		return {"ok": false}
	return {"ok": undo.redo()}


func load_brush_png(path: String) -> Dictionary:
	if brushes == null:
		return {"ok": false, "error": "no brushes"}
	var id := brushes.load_png(path)
	if id.is_empty():
		return {"ok": false, "error": "load failed"}
	if tools != null:
		tools.set_brush_id(id)
	return {"ok": true, "brush_id": id}


func save_png(path: String = "user://paint_export.png") -> Dictionary:
	if compositor == null:
		return {"ok": false, "error": "no compositor"}
	var err := compositor.save_png(path)
	return {"ok": err == OK, "path": path, "error": error_string(err) if err != OK else ""}


## Merged visible layers → one PNG (compositor flatten). JSON-friendly base64.
func canvas_png() -> Dictionary:
	if compositor == null:
		return {"ok": false, "error": "no compositor"}
	var payload := compositor.export_png()
	if not bool(payload.get("ok", false)):
		return payload
	return payload


## Raw PNG bytes for REST image/png responses.
func canvas_png_bytes() -> PackedByteArray:
	if compositor == null:
		return PackedByteArray()
	return compositor.export_png_bytes()


func _color_dict(c: Color) -> Dictionary:
	return {"r": c.r, "g": c.g, "b": c.b, "a": c.a}
