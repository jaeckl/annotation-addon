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
@Bind var toggle_grid: Button
@Bind var toggle_snap: Button
@Bind var snap_1: Button
@Bind var snap_2: Button
@Bind var snap_4: Button
@Bind var snap_8: Button
@Bind var zoom_1: Button
@Bind var zoom_2: Button
@Bind var zoom_4: Button
@Bind var zoom_8: Button
@Bind var toggle_onion: Button
@Bind var btn_onion_layer: Button
@Bind var toggle_palette_lock: Button

@Inject var undo: PaintUndoStack
@Inject var document: PaintDocument
@Inject var compositor: PaintCompositor
@Inject var colors: PaintColorState


@Ready
func arm() -> void:
	_wire_tools()
	_wire_sizes()
	_wire_shapes()
	_wire_modes()
	_wire_file()
	_wire_pixel_art()
	_sync()
	if tools != null:
		tools.tool_changed.connect(_sync)
		tools.brush_changed.connect(_sync)
		tools.pixel_art_changed.connect(_sync)
	if colors != null:
		colors.colors_changed.connect(_sync)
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


func _wire_pixel_art() -> void:
	Bindings.on(toggle_grid.pressed).to(_toggle_grid)
	Bindings.on(toggle_snap.pressed).to(_toggle_snap)
	Bindings.on(snap_1.pressed).to(_snap_cell.bind(1))
	Bindings.on(snap_2.pressed).to(_snap_cell.bind(2))
	Bindings.on(snap_4.pressed).to(_snap_cell.bind(4))
	Bindings.on(snap_8.pressed).to(_snap_cell.bind(8))
	Bindings.on(zoom_1.pressed).to(_zoom.bind(1))
	Bindings.on(zoom_2.pressed).to(_zoom.bind(2))
	Bindings.on(zoom_4.pressed).to(_zoom.bind(4))
	Bindings.on(zoom_8.pressed).to(_zoom.bind(8))
	Bindings.on(toggle_onion.pressed).to(_toggle_onion)
	Bindings.on(btn_onion_layer.pressed).to(_onion_from_layer)
	Bindings.on(toggle_palette_lock.pressed).to(_toggle_palette_lock)


func _toggle_grid() -> void:
	if tools == null:
		return
	tools.set_grid_visible(not tools.grid_visible)
	_sync()


func _toggle_snap() -> void:
	if tools == null:
		return
	tools.set_snap_enabled(not tools.snap_enabled)
	_sync()


func _snap_cell(cell: int) -> void:
	if tools == null:
		return
	tools.set_snap_cell(cell)
	if not tools.snap_enabled:
		tools.set_snap_enabled(true)
	_sync()


func _zoom(level: int) -> void:
	if tools == null:
		return
	tools.set_zoom_level(level)
	_sync()


func _toggle_onion() -> void:
	if tools == null:
		return
	tools.set_onion_visible(not tools.onion_visible)
	_sync()


func _onion_from_layer() -> void:
	if tools == null or document == null:
		return
	tools.set_onion_from_layer(document.active_layer())
	_sync()


func _toggle_palette_lock() -> void:
	if colors == null:
		return
	colors.set_palette_lock(not colors.palette_lock)
	_sync()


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
	model.grid_visible = tools.grid_visible
	model.snap_enabled = tools.snap_enabled
	model.snap_cell = tools.snap_cell
	model.zoom_level = tools.zoom_level
	model.onion_visible = tools.onion_visible
	model.palette_lock = colors.palette_lock if colors != null else false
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
	_set_toggle(toggle_grid, model.grid_visible)
	_set_toggle(toggle_snap, model.snap_enabled)
	_set_toggle(snap_1, model.snap_cell == 1)
	_set_toggle(snap_2, model.snap_cell == 2)
	_set_toggle(snap_4, model.snap_cell == 4)
	_set_toggle(snap_8, model.snap_cell == 8)
	_set_toggle(zoom_1, model.zoom_level == 1)
	_set_toggle(zoom_2, model.zoom_level == 2)
	_set_toggle(zoom_4, model.zoom_level == 4)
	_set_toggle(zoom_8, model.zoom_level == 8)
	_set_toggle(toggle_onion, model.onion_visible)
	_set_toggle(toggle_palette_lock, model.palette_lock)


func _set_toggle(btn: Button, on: bool) -> void:
	if btn == null:
		return
	btn.button_pressed = on
