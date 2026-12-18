class_name PaintOpsTestHelper
extends RefCounted

## Manual wiring for paint remote ops without full IoC (GUT).


static func make_ops(w: int = 64, h: int = 48) -> PaintRemoteOps:
	var doc := PaintDocument.new()
	doc.new_document(w, h)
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
	var ops := PaintRemoteOps.new()
	ops.document = doc
	ops.colors = colors
	ops.tools = tools
	ops.brushes = brushes
	ops.strokes = strokes
	ops.shapes = shapes
	ops.undo = undo
	ops.compositor = comp
	return ops
