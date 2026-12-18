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


@McpTool(name="set_grid", description="Show or hide the pixel grid overlay")
func set_grid(visible: bool) -> Dictionary:
	return ops.set_grid(visible) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="set_snap", description="Enable stroke snap; optional cell size 1/2/4/8")
func set_snap(enabled: bool, cell: int = -1) -> Dictionary:
	return ops.set_snap(enabled, cell) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="set_zoom", description="Nearest-neighbor integer zoom: 1, 2, 4, or 8")
func set_zoom(level: int) -> Dictionary:
	return ops.set_zoom(level) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="set_onion", description="Toggle onion underlay visibility/opacity")
func set_onion(visible: bool = true, opacity: float = -1.0) -> Dictionary:
	return ops.set_onion(visible, opacity) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="load_onion_png", description="Load a PNG as onion/reference underlay")
func load_onion_png(path: String) -> Dictionary:
	return ops.load_onion_png(path) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="onion_from_layer", description="Use a layer (or active) as onion reference")
func onion_from_layer(layer_id: String = "") -> Dictionary:
	return ops.onion_from_layer(layer_id) if ops else {"ok": false, "error": "no ops"}


@McpTool(name="clear_onion", description="Clear onion reference underlay")
func clear_onion() -> Dictionary:
	return ops.clear_onion() if ops else {"ok": false, "error": "no ops"}


@McpTool(name="set_palette_lock", description="Lock Color1/2 + fill to fixed palette")
func set_palette_lock(on: bool) -> Dictionary:
	return ops.set_palette_lock(on) if ops else {"ok": false, "error": "no ops"}
