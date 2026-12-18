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
