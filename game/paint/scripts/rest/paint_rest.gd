@RestController("/api/paint")
class_name PaintRest
extends RefCounted

## HTTP mirror of PaintMcp tools. Separate from @McpServer / MVC (cross-stack M5/D).
## Listens only when server/enabled=true (ioc_web default false).

@Inject var ops: PaintRemoteOps


@GetMapping("/info")
func info() -> Dictionary:
	return ops.paint_info() if ops else {"ok": false, "error": "no ops"}


@PostMapping("/color")
func set_color(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.set_color(
		String(body.get("which", "color1")),
		float(body.get("r", 0.0)),
		float(body.get("g", 0.0)),
		float(body.get("b", 0.0)),
		float(body.get("a", 1.0)),
	)


@PostMapping("/layers")
@ResponseStatus(201)
func new_layer(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.new_layer(String(body.get("name", "Layer")))


@PostMapping("/layers/{layer_id}/opacity")
func set_layer_opacity(@PathVariable layer_id: String, @RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.set_layer_opacity(layer_id, float(body.get("opacity", 1.0)))


@PostMapping("/stamp")
func stamp_brush(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.stamp_brush(
		int(body.get("x", 0)),
		int(body.get("y", 0)),
		String(body.get("brush_id", "")),
		bool(body.get("use_color2", false)),
	)


@PostMapping("/stroke")
func stroke_line(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.stroke_line(
		int(body.get("x0", 0)),
		int(body.get("y0", 0)),
		int(body.get("x1", 0)),
		int(body.get("y1", 0)),
		String(body.get("tool", "pencil")),
	)


@PostMapping("/fill")
func flood_fill(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.flood_fill(
		int(body.get("x", 0)),
		int(body.get("y", 0)),
		bool(body.get("use_color2", false)),
	)


@PostMapping("/shapes")
func add_shape(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.add_shape(
		String(body.get("kind", "rect")),
		int(body.get("x0", 0)),
		int(body.get("y0", 0)),
		int(body.get("x1", 0)),
		int(body.get("y1", 0)),
		bool(body.get("commit", true)),
	)


@PostMapping("/undo")
func undo_tool() -> Dictionary:
	return ops.undo_op() if ops else {"ok": false}


@PostMapping("/redo")
func redo_tool() -> Dictionary:
	return ops.redo_op() if ops else {"ok": false}


@PostMapping("/brushes/load")
func load_brush_png(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.load_brush_png(String(body.get("path", "")))


@PostMapping("/save")
func save_png(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.save_png(String(body.get("path", "user://paint_export.png")))


@GetMapping("/canvas")
func canvas_png_json() -> Dictionary:
	## Merged visible layers as one PNG, base64 in JSON (same shape as MCP canvas_png).
	return ops.canvas_png() if ops else {"ok": false, "error": "no ops"}


@GetMapping(path="/canvas.png", produces="image/png")
func canvas_png_raw() -> PackedByteArray:
	## Raw image/png bytes of the merged composite.
	if ops == null:
		return PackedByteArray()
	return ops.canvas_png_bytes()


@PostMapping("/grid")
func set_grid(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.set_grid(bool(body.get("visible", true)))


@PostMapping("/snap")
func set_snap(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.set_snap(bool(body.get("enabled", true)), int(body.get("cell", -1)))


@PostMapping("/zoom")
func set_zoom(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.set_zoom(int(body.get("level", 1)))


@PostMapping("/onion")
func set_onion(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.set_onion(bool(body.get("visible", true)), float(body.get("opacity", -1.0)))


@PostMapping("/onion/load")
func load_onion_png(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.load_onion_png(String(body.get("path", "")))


@PostMapping("/onion/from-layer")
func onion_from_layer(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.onion_from_layer(String(body.get("layer_id", "")))


@PostMapping("/onion/clear")
func clear_onion() -> Dictionary:
	return ops.clear_onion() if ops else {"ok": false, "error": "no ops"}


@PostMapping("/palette-lock")
func set_palette_lock(@RequestBody body: Dictionary) -> Dictionary:
	if ops == null:
		return {"ok": false, "error": "no ops"}
	return ops.set_palette_lock(bool(body.get("on", true)))
