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
		"grid_visible": tools.grid_visible if tools else false,
		"snap_enabled": tools.snap_enabled if tools else false,
		"snap_cell": tools.snap_cell if tools else 1,
		"zoom_level": tools.zoom_level if tools else 1,
		"onion_visible": tools.onion_visible if tools else false,
		"onion_opacity": tools.onion_opacity if tools else 0.0,
		"onion_path": tools.onion_path if tools else "",
		"palette_lock": colors.palette_lock if colors else false,
		"palette_size": colors.palette.size() if colors else 0,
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
	var p := _snap(Vector2i(x, y))
	return {"ok": strokes.stamp_once(p, brush_id, use_color2), "x": p.x, "y": p.y}


func stroke_line(x0: int, y0: int, x1: int, y1: int, tool: String = "pencil") -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	var a := _snap(Vector2i(x0, y0))
	var b := _snap(Vector2i(x1, y1))
	return {
		"ok": strokes.stroke_line(a.x, a.y, b.x, b.y, tool, false),
		"x0": a.x, "y0": a.y, "x1": b.x, "y1": b.y,
	}


func flood_fill(x: int, y: int, use_color2: bool = false) -> Dictionary:
	if strokes == null:
		return {"ok": false, "error": "no strokes"}
	var p := _snap(Vector2i(x, y))
	return {"ok": strokes.flood_fill(p.x, p.y, use_color2), "x": p.x, "y": p.y}


func add_shape(kind: String, x0: int, y0: int, x1: int, y1: int, commit: bool = true) -> Dictionary:
	if shapes == null:
		return {"ok": false, "error": "no shapes"}
	var a := _snap(Vector2i(x0, y0))
	var b := _snap(Vector2i(x1, y1))
	return shapes.add_shape(kind, a.x, a.y, b.x, b.y, commit)


func set_grid(visible: bool) -> Dictionary:
	if tools == null:
		return {"ok": false, "error": "no tools"}
	tools.set_grid_visible(visible)
	return {"ok": true, "grid_visible": tools.grid_visible}


func set_snap(enabled: bool, cell: int = -1) -> Dictionary:
	if tools == null:
		return {"ok": false, "error": "no tools"}
	tools.set_snap_enabled(enabled)
	if cell > 0:
		tools.set_snap_cell(cell)
	return {"ok": true, "snap_enabled": tools.snap_enabled, "snap_cell": tools.snap_cell}


func set_zoom(level: int) -> Dictionary:
	if tools == null:
		return {"ok": false, "error": "no tools"}
	tools.set_zoom_level(level)
	return {"ok": true, "zoom_level": tools.zoom_level, "zoom": tools.zoom}


func set_onion(visible: bool = true, opacity: float = -1.0) -> Dictionary:
	if tools == null:
		return {"ok": false, "error": "no tools"}
	tools.set_onion_visible(visible)
	if opacity >= 0.0:
		tools.set_onion_opacity(opacity)
	return {
		"ok": true,
		"onion_visible": tools.onion_visible,
		"onion_opacity": tools.onion_opacity,
		"onion_path": tools.onion_path,
	}


func load_onion_png(path: String) -> Dictionary:
	if tools == null:
		return {"ok": false, "error": "no tools"}
	if not tools.load_onion_png(path):
		return {"ok": false, "error": "load failed"}
	return {
		"ok": true,
		"onion_visible": tools.onion_visible,
		"onion_path": tools.onion_path,
		"onion_opacity": tools.onion_opacity,
	}


func onion_from_layer(layer_id: String = "") -> Dictionary:
	if tools == null or document == null:
		return {"ok": false, "error": "no tools"}
	var layer: PaintLayer = null
	if layer_id.is_empty():
		layer = document.active_layer()
	else:
		layer = document.layer_by_id(layer_id)
	if not tools.set_onion_from_layer(layer):
		return {"ok": false, "error": "layer missing"}
	return {"ok": true, "onion_path": tools.onion_path, "onion_visible": tools.onion_visible}


func clear_onion() -> Dictionary:
	if tools == null:
		return {"ok": false, "error": "no tools"}
	tools.clear_onion()
	return {"ok": true}


func set_palette_lock(on: bool) -> Dictionary:
	if colors == null:
		return {"ok": false, "error": "no colors"}
	colors.set_palette_lock(on)
	return {
		"ok": true,
		"palette_lock": colors.palette_lock,
		"color1": _color_dict(colors.color1),
		"color2": _color_dict(colors.color2),
	}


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


func _snap(pos: Vector2i) -> Vector2i:
	if tools == null:
		return pos
	return tools.snap_pixel(pos)


func _color_dict(c: Color) -> Dictionary:
	return {"r": c.r, "g": c.g, "b": c.b, "a": c.a}
