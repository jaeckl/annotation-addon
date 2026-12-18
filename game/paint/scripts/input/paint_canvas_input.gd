@SceneScoped
@Component
class_name PaintCanvasInput
extends RefCounted

## Pointer bridge: LMB Color1, RMB Color2. Hotkeys for undo/tools/sizes.
## Pixel-art: snap, grid overlay, NN zoom, onion underlay.

@Inject var document: PaintDocument
@Inject var tools: PaintToolState
@Inject var colors: PaintColorState
@Inject var strokes: PaintStrokeEngine
@Inject var shapes: PaintShapeEditor
@Inject var compositor: PaintCompositor
@Inject var undo: PaintUndoStack
@Inject var view: PaintShellView

var _canvas: Control
var _overlay: Control
var _texture_rect: TextureRect
var _onion_rect: TextureRect
var _dragging: bool = false
var _right: bool = false
var _shape_dragging: bool = false
var _creating_shape: bool = false


@Ready
func arm() -> void:
	if view == null:
		return
	_canvas = view.get_node_or_null("%paint_canvas") as Control
	_overlay = view.get_node_or_null("%shape_overlay") as Control
	_texture_rect = view.get_node_or_null("%canvas_texture") as TextureRect
	_onion_rect = view.get_node_or_null("%onion_texture") as TextureRect
	if _canvas != null:
		_canvas.gui_input.connect(_on_canvas_gui)
		_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	if _overlay != null:
		_overlay.draw.connect(_on_overlay_draw)
	if _texture_rect != null:
		_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _onion_rect != null:
		_onion_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tools != null:
		tools.shape_draft_changed.connect(_redraw_overlay)
		tools.pixel_art_changed.connect(_on_pixel_art_changed)
	_refresh_texture()
	_refresh_onion()
	if document != null:
		document.changed.connect(_refresh_texture)


@Process
func tick(_delta: float) -> void:
	_refresh_texture()


@UnhandledInput
@OncePer("frame")
func on_hotkeys(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.ctrl_pressed and key.keycode == KEY_Z:
			if key.shift_pressed:
				if undo != null:
					undo.redo()
			elif undo != null:
				undo.undo()
			return true
		if key.ctrl_pressed and key.keycode == KEY_Y:
			if undo != null:
				undo.redo()
			return true
		if key.keycode == KEY_ENTER and tools != null and tools.has_shape_draft():
			shapes.commit_to_layer()
			_redraw_overlay()
			return true
		if key.keycode == KEY_ESCAPE and tools != null and tools.has_shape_draft():
			shapes.cancel()
			_redraw_overlay()
			return true
		match key.keycode:
			KEY_B:
				tools.set_tool(PaintToolState.Tool.BRUSH)
				return true
			KEY_P:
				tools.set_tool(PaintToolState.Tool.PENCIL)
				return true
			KEY_E:
				tools.set_tool(PaintToolState.Tool.ERASER)
				return true
			KEY_G:
				tools.set_tool(PaintToolState.Tool.FILL)
				return true
			KEY_I:
				tools.set_tool(PaintToolState.Tool.PICKER)
				return true
			KEY_BRACKETLEFT:
				tools.set_brush_size(tools.brush_size - 1)
				return true
			KEY_BRACKETRIGHT:
				tools.set_brush_size(tools.brush_size + 1)
				return true
	return false


func _on_pixel_art_changed() -> void:
	_apply_zoom()
	_refresh_onion()
	_redraw_overlay()


func _on_canvas_gui(event: InputEvent) -> void:
	if _canvas == null or tools == null:
		return
	var pos := _snap(_to_pixel(_canvas.get_local_mouse_position()))
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
			return
		_right = mb.button_index == MOUSE_BUTTON_RIGHT
		if mb.pressed:
			_pointer_down(pos)
		else:
			_pointer_up(pos)
		_canvas.accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_pointer_drag(_snap(_to_pixel(_canvas.get_local_mouse_position())))
		_canvas.accept_event()


func _pointer_down(pos: Vector2i) -> void:
	_dragging = true
	match tools.tool:
		PaintToolState.Tool.PENCIL, PaintToolState.Tool.BRUSH, PaintToolState.Tool.ERASER:
			strokes.begin_stroke(_right)
			strokes.continue_stroke(pos)
		PaintToolState.Tool.FILL:
			strokes.flood_fill(pos.x, pos.y, _right)
			_dragging = false
		PaintToolState.Tool.PICKER:
			_pick(pos)
			_dragging = false
		PaintToolState.Tool.SHAPE:
			var handle := shapes.hit_test(pos)
			if handle != PaintShapeEditor.Handle.NONE and tools.has_shape_draft():
				shapes.begin_handle_drag(handle, pos)
				_shape_dragging = true
				_creating_shape = false
			else:
				if tools.has_shape_draft():
					shapes.commit_to_layer()
				shapes.begin_create(pos)
				_shape_dragging = true
				_creating_shape = true
			_redraw_overlay()
		PaintToolState.Tool.ZOOM:
			tools.cycle_zoom(_right)
			_dragging = false
		_:
			_dragging = false


func _pointer_drag(pos: Vector2i) -> void:
	match tools.tool:
		PaintToolState.Tool.PENCIL, PaintToolState.Tool.BRUSH, PaintToolState.Tool.ERASER:
			strokes.continue_stroke(pos)
		PaintToolState.Tool.SHAPE:
			if _shape_dragging:
				if _creating_shape:
					shapes.update_create(pos, Input.is_key_pressed(KEY_SHIFT))
				else:
					shapes.apply_handle_drag(pos)
				_redraw_overlay()
		_:
			pass


func _pointer_up(_pos: Vector2i) -> void:
	if not _dragging and not _shape_dragging:
		return
	match tools.tool:
		PaintToolState.Tool.PENCIL, PaintToolState.Tool.BRUSH, PaintToolState.Tool.ERASER:
			strokes.end_stroke()
		PaintToolState.Tool.SHAPE:
			shapes.end_drag()
			_shape_dragging = false
			_creating_shape = false
			_redraw_overlay()
		_:
			pass
	_dragging = false


func _pick(pos: Vector2i) -> void:
	if compositor == null or colors == null:
		return
	var c := compositor.sample(pos.x, pos.y)
	if _right:
		colors.set_color2(c)
	else:
		colors.set_color1(c)


func _snap(pos: Vector2i) -> Vector2i:
	if tools == null:
		return pos
	return tools.snap_pixel(pos)


func _to_pixel(local: Vector2) -> Vector2i:
	var zoom := tools.zoom if tools != null else 1.0
	return Vector2i(int(local.x / zoom), int(local.y / zoom))


func _refresh_texture() -> void:
	if _texture_rect == null or compositor == null:
		return
	var tex := compositor.get_texture()
	if tex != null:
		_texture_rect.texture = tex
		if tex is ImageTexture:
			(tex as ImageTexture).set_size_override(Vector2i.ZERO)
	_apply_zoom()


func _refresh_onion() -> void:
	if _onion_rect == null or tools == null:
		return
	var show := tools.onion_visible and tools.onion_image != null
	_onion_rect.visible = show
	if not show:
		return
	_onion_rect.modulate = Color(1, 1, 1, tools.onion_opacity)
	_onion_rect.texture = ImageTexture.create_from_image(tools.onion_image)


func _apply_zoom() -> void:
	if _texture_rect == null or document == null or tools == null:
		return
	var z := float(tools.zoom_level)
	tools.zoom = z
	var size := Vector2(document.size) * z
	_texture_rect.custom_minimum_size = size
	_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _onion_rect != null:
		_onion_rect.custom_minimum_size = size
		_onion_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _canvas != null:
		_canvas.custom_minimum_size = size
	if _overlay != null:
		_overlay.custom_minimum_size = size
		_overlay.queue_redraw()


func _redraw_overlay() -> void:
	if _overlay != null:
		_overlay.queue_redraw()


func _on_overlay_draw() -> void:
	if _overlay == null or tools == null:
		return
	var z := tools.zoom
	_draw_grid(z)
	if not tools.has_shape_draft():
		return
	var draft := tools.shape_draft
	var outline: Color = draft.get("outline_color", Color.BLACK)
	var fill: Color = draft.get("fill_color", Color.WHITE)
	var a: Vector2i = draft["a"]
	var b: Vector2i = draft["b"]
	var kind: int = int(draft.get("kind", 0))
	if kind == int(PaintToolState.ShapeKind.LINE):
		_overlay.draw_line(Vector2(a) * z, Vector2(b) * z, outline, maxf(1.0, float(draft.get("stroke_width", 2)) * z))
		_draw_handle(Vector2(a) * z)
		_draw_handle(Vector2(b) * z)
		return
	var rect := Rect2(
		Vector2(mini(a.x, b.x), mini(a.y, b.y)) * z,
		Vector2(absi(a.x - b.x), absi(a.y - b.y)) * z
	)
	if int(draft.get("fill_mode", 1)) == int(PaintToolState.FillMode.SOLID):
		if kind == int(PaintToolState.ShapeKind.ELLIPSE):
			_overlay.draw_colored_polygon(_ellipse_points(rect), fill)
		else:
			_overlay.draw_rect(rect, fill, true)
	if int(draft.get("outline_mode", 0)) == int(PaintToolState.OutlineMode.SOLID):
		if kind == int(PaintToolState.ShapeKind.ELLIPSE):
			_draw_ellipse_outline(rect, outline)
		else:
			_overlay.draw_rect(rect, outline, false, maxf(1.0, float(draft.get("stroke_width", 2)) * z))
	var pts := [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		Vector2(rect.position.x, rect.end.y),
		rect.end,
		Vector2(rect.get_center().x, rect.position.y),
		Vector2(rect.get_center().x, rect.end.y),
		Vector2(rect.position.x, rect.get_center().y),
		Vector2(rect.end.x, rect.get_center().y),
	]
	for p in pts:
		_draw_handle(p)


func _draw_grid(z: float) -> void:
	if tools == null or not tools.grid_visible or document == null:
		return
	var cell := maxi(1, tools.snap_cell if tools.snap_enabled else 1)
	var w := document.size.x
	var h := document.size.y
	var color := Color(0.2, 0.55, 0.95, 0.35)
	for x in range(0, w + 1, cell):
		var px := float(x) * z
		_overlay.draw_line(Vector2(px, 0), Vector2(px, float(h) * z), color, 1.0)
	for y in range(0, h + 1, cell):
		var py := float(y) * z
		_overlay.draw_line(Vector2(0, py), Vector2(float(w) * z, py), color, 1.0)


func _draw_handle(p: Vector2) -> void:
	var r := Rect2(p - Vector2(4, 4), Vector2(8, 8))
	_overlay.draw_rect(r, Color.WHITE, true)
	_overlay.draw_rect(r, Color.BLACK, false, 1.0)


func _draw_ellipse_outline(rect: Rect2, color: Color) -> void:
	var pts := _ellipse_points(rect)
	for i in pts.size():
		_overlay.draw_line(pts[i], pts[(i + 1) % pts.size()], color, 2.0)


func _ellipse_points(rect: Rect2) -> PackedVector2Array:
	var c := rect.get_center()
	var rx := rect.size.x * 0.5
	var ry := rect.size.y * 0.5
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 64:
		var ang := TAU * float(i) / 64.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts
