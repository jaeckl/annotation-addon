@Controller
@SceneScoped
@Component
class_name PaintToolStripController
extends RefCounted

## Tool strip + size chips + shape modes. Buttons, not OptionButtons.

@Inject var view: PaintShellView
@Inject var model: PaintToolStripModel
@Inject var tools: PaintToolState
@Inject var shapes: PaintShapeEditor
@Inject var screens: ScreenHost

@Bind var tool_pencil: Button
@Bind var tool_brush: Button
@Bind var tool_eraser: Button
@Bind var tool_fill: Button
@Bind var tool_picker: Button
@Bind var tool_select: Button
@Bind var tool_zoom: Button
@Bind var shape_line: Button
@Bind var shape_rect: Button
@Bind var shape_round: Button
@Bind var shape_ellipse: Button
@Bind var size_1: Button
@Bind var size_3: Button
@Bind var size_5: Button
@Bind var size_8: Button
@Bind var size_12: Button
@Bind var brush_round: Button
@Bind var brush_square: Button
@Bind var outline_solid: Button
@Bind var outline_none: Button
@Bind var fill_solid: Button
@Bind var fill_none: Button
@Bind var btn_undo: Button
@Bind var btn_redo: Button
@Bind var btn_new: Button
@Bind var btn_save: Button

@Inject var undo: PaintUndoStack
@Inject var document: PaintDocument
@Inject var compositor: PaintCompositor


@Ready
func arm() -> void:
	_wire_tools()
	_wire_sizes()
	_wire_shapes()
	_wire_modes()
	_wire_file()
	_sync()
	if tools != null:
		tools.tool_changed.connect(_sync)
		tools.brush_changed.connect(_sync)
	screens.show(view)


func _wire_tools() -> void:
	Bindings.on(tool_pencil.pressed).to(_pick_pencil)
	Bindings.on(tool_brush.pressed).to(_pick_brush)
	Bindings.on(tool_eraser.pressed).to(_pick_eraser)
	Bindings.on(tool_fill.pressed).to(_pick_fill)
	Bindings.on(tool_picker.pressed).to(_pick_picker)
	Bindings.on(tool_select.pressed).to(_pick_select)
	Bindings.on(tool_zoom.pressed).to(_pick_zoom)


func _wire_sizes() -> void:
	Bindings.on(size_1.pressed).to(_size.bind(1))
	Bindings.on(size_3.pressed).to(_size.bind(3))
	Bindings.on(size_5.pressed).to(_size.bind(5))
	Bindings.on(size_8.pressed).to(_size.bind(8))
	Bindings.on(size_12.pressed).to(_size.bind(12))
	Bindings.on(brush_round.pressed).to(_brush.bind("round"))
	Bindings.on(brush_square.pressed).to(_brush.bind("square"))


func _wire_shapes() -> void:
	Bindings.on(shape_line.pressed).to(_shape.bind(PaintToolState.ShapeKind.LINE))
	Bindings.on(shape_rect.pressed).to(_shape.bind(PaintToolState.ShapeKind.RECT))
	Bindings.on(shape_round.pressed).to(_shape.bind(PaintToolState.ShapeKind.ROUNDED_RECT))
	Bindings.on(shape_ellipse.pressed).to(_shape.bind(PaintToolState.ShapeKind.ELLIPSE))


func _wire_modes() -> void:
	Bindings.on(outline_solid.pressed).to(_outline.bind(true))
	Bindings.on(outline_none.pressed).to(_outline.bind(false))
	Bindings.on(fill_solid.pressed).to(_fill.bind(true))
	Bindings.on(fill_none.pressed).to(_fill.bind(false))


func _wire_file() -> void:
	Bindings.on(btn_undo.pressed).to(_undo)
	Bindings.on(btn_redo.pressed).to(_redo)
	Bindings.on(btn_new.pressed).to(_new_doc)
	Bindings.on(btn_save.pressed).to(_save)


func _pick_pencil() -> void:
	_commit_draft_if_needed()
	tools.set_tool(PaintToolState.Tool.PENCIL)
	_sync()


func _pick_brush() -> void:
	_commit_draft_if_needed()
	tools.set_tool(PaintToolState.Tool.BRUSH)
	_sync()


func _pick_eraser() -> void:
	_commit_draft_if_needed()
	tools.set_tool(PaintToolState.Tool.ERASER)
	_sync()


func _pick_fill() -> void:
	_commit_draft_if_needed()
	tools.set_tool(PaintToolState.Tool.FILL)
	_sync()


func _pick_picker() -> void:
	_commit_draft_if_needed()
	tools.set_tool(PaintToolState.Tool.PICKER)
	_sync()


func _pick_select() -> void:
	_commit_draft_if_needed()
	tools.set_tool(PaintToolState.Tool.SELECT_RECT)
	_sync()


func _pick_zoom() -> void:
	_commit_draft_if_needed()
	tools.set_tool(PaintToolState.Tool.ZOOM)
	_sync()


func _size(n: int) -> void:
	tools.set_brush_size(n)
	if shapes != null:
		shapes.sync_colors_from_state()
	_sync()


func _brush(id: String) -> void:
	tools.set_brush_id(id)
	tools.set_tool(PaintToolState.Tool.BRUSH)
	_sync()


func _shape(kind: PaintToolState.ShapeKind) -> void:
	tools.set_shape_kind(kind)
	_sync()


func _outline(solid: bool) -> void:
	tools.outline_mode = PaintToolState.OutlineMode.SOLID if solid else PaintToolState.OutlineMode.NONE
	if shapes != null:
		shapes.sync_colors_from_state()
	_sync()


func _fill(solid: bool) -> void:
	tools.fill_mode = PaintToolState.FillMode.SOLID if solid else PaintToolState.FillMode.NONE
	if shapes != null:
		shapes.sync_colors_from_state()
	_sync()


func _undo() -> void:
	if undo != null:
		undo.undo()


func _redo() -> void:
	if undo != null:
		undo.redo()


func _new_doc() -> void:
	if shapes != null:
		shapes.cancel()
	if document != null:
		document.new_document()
	if undo != null:
		undo.clear()


func _save() -> void:
	if compositor == null:
		return
	var path := "user://paint_export.png"
	var err := compositor.save_png(path)
	if err != OK:
		push_error("Paint: save failed (%s)." % error_string(err))


func _commit_draft_if_needed() -> void:
	if tools != null and tools.has_shape_draft() and shapes != null:
		shapes.commit_to_layer()


func _sync() -> void:
	if model == null or tools == null:
		return
	model.tool_name = tools.tool_name()
	model.brush_size = tools.brush_size
	model.brush_id = tools.brush_id
	model.outline_solid = tools.outline_mode == PaintToolState.OutlineMode.SOLID
	model.fill_solid = tools.fill_mode == PaintToolState.FillMode.SOLID
	match tools.shape_kind:
		PaintToolState.ShapeKind.LINE:
			model.shape_kind = "line"
		PaintToolState.ShapeKind.ELLIPSE:
			model.shape_kind = "ellipse"
		PaintToolState.ShapeKind.ROUNDED_RECT:
			model.shape_kind = "round"
		_:
			model.shape_kind = "rect"
	_press_tool_buttons()


func _press_tool_buttons() -> void:
	_set_toggle(tool_pencil, tools.tool == PaintToolState.Tool.PENCIL)
	_set_toggle(tool_brush, tools.tool == PaintToolState.Tool.BRUSH)
	_set_toggle(tool_eraser, tools.tool == PaintToolState.Tool.ERASER)
	_set_toggle(tool_fill, tools.tool == PaintToolState.Tool.FILL)
	_set_toggle(tool_picker, tools.tool == PaintToolState.Tool.PICKER)
	_set_toggle(tool_select, tools.tool == PaintToolState.Tool.SELECT_RECT)
	_set_toggle(tool_zoom, tools.tool == PaintToolState.Tool.ZOOM)
	_set_toggle(shape_line, tools.tool == PaintToolState.Tool.SHAPE and tools.shape_kind == PaintToolState.ShapeKind.LINE)
	_set_toggle(shape_rect, tools.tool == PaintToolState.Tool.SHAPE and tools.shape_kind == PaintToolState.ShapeKind.RECT)
	_set_toggle(shape_round, tools.tool == PaintToolState.Tool.SHAPE and tools.shape_kind == PaintToolState.ShapeKind.ROUNDED_RECT)
	_set_toggle(shape_ellipse, tools.tool == PaintToolState.Tool.SHAPE and tools.shape_kind == PaintToolState.ShapeKind.ELLIPSE)
	_set_toggle(size_1, tools.brush_size == 1)
	_set_toggle(size_3, tools.brush_size == 3)
	_set_toggle(size_5, tools.brush_size == 5)
	_set_toggle(size_8, tools.brush_size == 8)
	_set_toggle(size_12, tools.brush_size == 12)
	_set_toggle(brush_round, tools.brush_id == "round")
	_set_toggle(brush_square, tools.brush_id == "square")
	_set_toggle(outline_solid, model.outline_solid)
	_set_toggle(outline_none, not model.outline_solid)
	_set_toggle(fill_solid, model.fill_solid)
	_set_toggle(fill_none, not model.fill_solid)


func _set_toggle(btn: Button, on: bool) -> void:
	if btn == null:
		return
	btn.button_pressed = on
