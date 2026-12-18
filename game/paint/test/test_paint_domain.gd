extends GutTest


func _doc(w: int = 64, h: int = 48) -> PaintDocument:
	var doc := PaintDocument.new()
	doc.new_document(w, h)
	return doc


func test_new_document_has_one_layer() -> void:
	var doc := _doc()
	assert_eq(doc.layers.size(), 1)
	assert_false(doc.active_layer_id.is_empty())
	assert_eq(doc.size, Vector2i(64, 48))


func test_add_reorder_opacity() -> void:
	var doc := _doc()
	var id := doc.add_layer("Top")
	assert_eq(doc.layers.size(), 2)
	assert_eq(doc.active_layer_id, id)
	assert_true(doc.set_layer_opacity(id, 0.5))
	assert_eq(doc.layer_by_id(id).opacity, 0.5)
	var bottom := doc.layers[0].id
	assert_true(doc.reorder_layer(id, 0))
	assert_eq(doc.layers[0].id, id)
	assert_true(doc.set_layer_visible(bottom, false))
	assert_false(doc.layer_by_id(bottom).visible)


func test_flood_fill_and_undo() -> void:
	var doc := _doc(32, 32)
	var colors := PaintColorState.new()
	colors.color1 = Color.RED
	var tools := PaintToolState.new()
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
	assert_true(strokes.flood_fill(1, 1, false))
	assert_eq(doc.active_layer().image.get_pixel(1, 1), Color.RED)
	assert_true(undo.can_undo())
	assert_true(undo.undo())
	assert_eq(doc.active_layer().image.get_pixel(1, 1).a, 0.0)
	assert_true(undo.redo())
	assert_eq(doc.active_layer().image.get_pixel(1, 1), Color.RED)


func test_eraser_clears_alpha() -> void:
	var doc := _doc(32, 32)
	var layer := doc.active_layer()
	layer.image.fill(Color.BLUE)
	var brushes := PaintBrushCatalog.new()
	brushes.boot()
	var dirty := brushes.erase_at(layer.image, Vector2i(16, 16), 8)
	assert_gt(dirty.get_area(), 0)
	assert_eq(layer.image.get_pixel(16, 16).a, 0.0)


func test_brush_stamp_bounds() -> void:
	var doc := _doc(16, 16)
	var brushes := PaintBrushCatalog.new()
	brushes.boot()
	var stamp := brushes.get_stamp("round")
	assert_not_null(stamp)
	brushes.stamp_at(doc.active_layer().image, stamp, Vector2i(8, 8), Color.GREEN, 5)
	assert_gt(doc.active_layer().image.get_pixel(8, 8).a, 0.0)


func test_shape_commit_rect() -> void:
	var doc := _doc(40, 40)
	var colors := PaintColorState.new()
	colors.color1 = Color.BLACK
	colors.color2 = Color.YELLOW
	var tools := PaintToolState.new()
	tools.fill_mode = PaintToolState.FillMode.SOLID
	tools.outline_mode = PaintToolState.OutlineMode.SOLID
	var undo := PaintUndoStack.new()
	undo.document = doc
	var shapes := PaintShapeEditor.new()
	shapes.document = doc
	shapes.colors = colors
	shapes.tools = tools
	shapes.undo = undo
	var result := shapes.add_shape("rect", 5, 5, 20, 15, true)
	assert_true(bool(result.get("ok", false)))
	assert_eq(doc.active_layer().image.get_pixel(10, 10), Color.YELLOW)


func test_compositor_flat_png_bytes() -> void:
	var doc := _doc(8, 8)
	doc.canvas_bg = Color.WHITE
	doc.active_layer().image.set_pixel(2, 2, Color.RED)
	doc.mark_dirty()
	var comp := PaintCompositor.new()
	comp.document = doc
	comp.recomposite()
	var flat := comp.get_composited()
	assert_eq(flat.get_pixel(2, 2), Color.RED)
	assert_eq(flat.get_pixel(0, 0), Color.WHITE)
	var exported := comp.export_png()
	assert_true(bool(exported.get("ok", false)))
	assert_eq(int(exported.get("width", 0)), 8)
	assert_eq(String(exported.get("mime", "")), "image/png")
	var raw := comp.export_png_bytes()
	assert_gt(raw.size(), 8)
	assert_eq(raw[0], 0x89)


func test_snap_pixel_cell_grid() -> void:
	var tools := PaintToolState.new()
	tools.set_snap_enabled(false)
	assert_eq(tools.snap_pixel(Vector2i(7, 9)), Vector2i(7, 9))
	tools.set_snap_enabled(true)
	tools.set_snap_cell(1)
	assert_eq(tools.snap_pixel(Vector2i(7, 9)), Vector2i(7, 9))
	tools.set_snap_cell(4)
	assert_eq(tools.snap_pixel(Vector2i(7, 9)), Vector2i(4, 8))
	tools.set_snap_cell(8)
	assert_eq(tools.snap_pixel(Vector2i(15, 3)), Vector2i(8, 0))
	## Invalid cell sizes normalize to 1.
	tools.set_snap_cell(3)
	assert_eq(tools.snap_cell, 1)


func test_zoom_level_nearest_neighbor_steps() -> void:
	var tools := PaintToolState.new()
	tools.set_zoom_level(1)
	assert_eq(tools.zoom_level, 1)
	assert_eq(tools.zoom, 1.0)
	tools.set_zoom_level(3)
	assert_eq(tools.zoom_level, 1)
	tools.set_zoom_level(4)
	assert_eq(tools.zoom_level, 4)
	assert_eq(tools.zoom, 4.0)
	tools.cycle_zoom(false)
	assert_eq(tools.zoom_level, 8)
	tools.cycle_zoom(false)
	assert_eq(tools.zoom_level, 8)
	tools.cycle_zoom(true)
	assert_eq(tools.zoom_level, 4)


func test_palette_lock_quantizes_colors() -> void:
	var colors := PaintColorState.new()
	colors.set_palette_lock(false)
	colors.set_color1(Color(0.9, 0.1, 0.1))
	assert_eq(colors.color1, Color(0.9, 0.1, 0.1))
	colors.set_palette_lock(true)
	## Near red → palette RED.
	assert_eq(colors.color1, Color.RED)
	colors.set_color1(Color(0.1, 0.1, 0.95))
	assert_eq(colors.color1, Color.BLUE)
	colors.set_color2(Color(0.95, 0.95, 0.1))
	assert_eq(colors.color2, Color.YELLOW)
	var q := colors.quantize(Color(0.2, 0.8, 0.2))
	assert_eq(q, Color.GREEN)


func test_onion_from_layer_and_clear() -> void:
	var doc := _doc(16, 16)
	doc.active_layer().image.set_pixel(2, 2, Color.MAGENTA)
	var tools := PaintToolState.new()
	assert_true(tools.set_onion_from_layer(doc.active_layer()))
	assert_true(tools.onion_visible)
	assert_not_null(tools.onion_image)
	assert_eq(tools.onion_image.get_pixel(2, 2), Color.MAGENTA)
	tools.set_onion_opacity(0.5)
	assert_eq(tools.onion_opacity, 0.5)
	tools.clear_onion()
	assert_false(tools.onion_visible)
	assert_null(tools.onion_image)


func test_remote_ops_snap_and_palette() -> void:
	var ops := PaintOpsTestHelper.make_ops(32, 32)
	ops.set_snap(true, 4)
	var stroked := ops.stroke_line(5, 6, 9, 10, "pencil")
	assert_true(bool(stroked.get("ok", false)))
	assert_eq(int(stroked.get("x0", -1)), 4)
	assert_eq(int(stroked.get("y0", -1)), 4)
	assert_eq(int(stroked.get("x1", -1)), 8)
	assert_eq(int(stroked.get("y1", -1)), 8)
	ops.set_zoom(8)
	assert_eq(ops.tools.zoom_level, 8)
	ops.set_palette_lock(true)
	ops.set_color("color1", 0.95, 0.05, 0.05, 1.0)
	assert_eq(ops.colors.color1, Color.RED)
	var info := ops.paint_info()
	assert_true(bool(info.get("snap_enabled", false)))
	assert_eq(int(info.get("snap_cell", 0)), 4)
	assert_eq(int(info.get("zoom_level", 0)), 8)
	assert_true(bool(info.get("palette_lock", false)))
