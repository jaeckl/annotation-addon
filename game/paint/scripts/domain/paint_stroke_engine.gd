@Component
@Eager
class_name PaintStrokeEngine
extends RefCounted

## Pencil / brush / eraser / fill on the active layer.

@Inject var document: PaintDocument
@Inject var colors: PaintColorState
@Inject var tools: PaintToolState
@Inject var brushes: PaintBrushCatalog
@Inject var undo: PaintUndoStack

var _stroke_before: Image
var _stroke_layer_id: String = ""
var _last_plot: Vector2i = Vector2i(-99999, -99999)
var _stroking: bool = false


func begin_stroke(right: bool = false) -> bool:
	var layer := document.active_layer() if document != null else null
	if layer == null or layer.image == null:
		return false
	_stroke_before = layer.image.duplicate()
	_stroke_layer_id = layer.id
	_last_plot = Vector2i(-99999, -99999)
	_stroking = true
	_right = right
	return true


var _right: bool = false


func continue_stroke(pos: Vector2i) -> void:
	if not _stroking:
		return
	var layer := document.active_layer() if document != null else null
	if layer == null or layer.image == null:
		return
	var color := colors.color_for_button(_right) if colors != null else Color.BLACK
	match tools.tool if tools != null else PaintToolState.Tool.PENCIL:
		PaintToolState.Tool.PENCIL:
			_plot_line(layer.image, _last_plot, pos, color, maxi(1, tools.brush_size if tools else 1), false)
		PaintToolState.Tool.BRUSH:
			_plot_line(layer.image, _last_plot, pos, color, tools.brush_size if tools else 3, true)
		PaintToolState.Tool.ERASER:
			_plot_erase(layer.image, _last_plot, pos, tools.brush_size if tools else 3)
		_:
			pass
	_last_plot = pos
	document.mark_dirty()


func end_stroke() -> void:
	if not _stroking:
		return
	_stroking = false
	var layer := document.layer_by_id(_stroke_layer_id) if document != null else null
	if layer == null or _stroke_before == null or undo == null:
		_stroke_before = null
		return
	var cmd := PaintCommand.LayerImageCommand.new(layer.id, _stroke_before, layer.image)
	undo.push_already_done(cmd)
	_stroke_before = null


func stamp_once(pos: Vector2i, brush_id: String = "", use_color2: bool = false) -> bool:
	var layer := document.active_layer() if document != null else null
	if layer == null or layer.image == null or brushes == null:
		return false
	var before := layer.image.duplicate()
	var tint := colors.color2 if use_color2 and colors != null else (colors.color1 if colors != null else Color.BLACK)
	var id := brush_id if not brush_id.is_empty() else (tools.brush_id if tools != null else "round")
	var stamp := brushes.get_stamp(id)
	var size_px := tools.brush_size if tools != null else 3
	brushes.stamp_at(layer.image, stamp, pos, tint, size_px)
	document.mark_dirty()
	if undo != null:
		undo.push_already_done(PaintCommand.LayerImageCommand.new(layer.id, before, layer.image))
	return true


func stroke_line(x0: int, y0: int, x1: int, y1: int, tool_name: String = "pencil", use_color2: bool = false) -> bool:
	var layer := document.active_layer() if document != null else null
	if layer == null or layer.image == null:
		return false
	var before := layer.image.duplicate()
	var color := colors.color2 if use_color2 and colors != null else (colors.color1 if colors != null else Color.BLACK)
	var size_px := tools.brush_size if tools != null else 3
	match tool_name.to_lower():
		"brush":
			_plot_line(layer.image, Vector2i(x0, y0), Vector2i(x1, y1), color, size_px, true)
		"eraser":
			_plot_erase(layer.image, Vector2i(x0, y0), Vector2i(x1, y1), size_px)
		_:
			_plot_line(layer.image, Vector2i(x0, y0), Vector2i(x1, y1), color, maxi(1, size_px), false)
	# Seed first point when line helpers skip equal start.
	if Vector2i(x0, y0) == Vector2i(x1, y1):
		if tool_name.to_lower() == "eraser":
			brushes.erase_at(layer.image, Vector2i(x0, y0), size_px)
		elif tool_name.to_lower() == "brush":
			brushes.stamp_at(layer.image, brushes.get_stamp(tools.brush_id if tools else "round"), Vector2i(x0, y0), color, size_px)
		else:
			_plot_hard(layer.image, Vector2i(x0, y0), color, maxi(1, size_px))
	document.mark_dirty()
	if undo != null:
		undo.push_already_done(PaintCommand.LayerImageCommand.new(layer.id, before, layer.image))
	return true


func flood_fill(x: int, y: int, use_color2: bool = false) -> bool:
	var layer := document.active_layer() if document != null else null
	if layer == null or layer.image == null:
		return false
	var img := layer.image
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return false
	var before := img.duplicate()
	var fill := colors.color2 if use_color2 and colors != null else (colors.color1 if colors != null else Color.BLACK)
	var target := img.get_pixel(x, y)
	if _colors_close(target, fill):
		return true
	var stack: Array[Vector2i] = [Vector2i(x, y)]
	var w := img.get_width()
	var h := img.get_height()
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		if not _colors_close(img.get_pixel(p.x, p.y), target):
			continue
		img.set_pixel(p.x, p.y, fill)
		stack.append(Vector2i(p.x + 1, p.y))
		stack.append(Vector2i(p.x - 1, p.y))
		stack.append(Vector2i(p.x, p.y + 1))
		stack.append(Vector2i(p.x, p.y - 1))
	document.mark_dirty()
	if undo != null:
		undo.push_already_done(PaintCommand.LayerImageCommand.new(layer.id, before, img))
	return true


func _plot_line(img: Image, from_pos: Vector2i, to_pos: Vector2i, color: Color, size_px: int, soft: bool) -> void:
	if from_pos.x < -90000:
		if soft and brushes != null:
			brushes.stamp_at(img, brushes.get_stamp(tools.brush_id if tools else "round"), to_pos, color, size_px)
		else:
			_plot_hard(img, to_pos, color, size_px)
		return
	var points := _bresenham(from_pos, to_pos)
	var spacing := maxi(1, size_px / 3)
	var i := 0
	for p in points:
		if i % spacing != 0 and p != to_pos:
			i += 1
			continue
		if soft and brushes != null:
			brushes.stamp_at(img, brushes.get_stamp(tools.brush_id if tools else "round"), p, color, size_px)
		else:
			_plot_hard(img, p, color, size_px)
		i += 1


func _plot_erase(img: Image, from_pos: Vector2i, to_pos: Vector2i, size_px: int) -> void:
	if brushes == null:
		return
	if from_pos.x < -90000:
		brushes.erase_at(img, to_pos, size_px)
		return
	var points := _bresenham(from_pos, to_pos)
	var spacing := maxi(1, size_px / 3)
	var i := 0
	for p in points:
		if i % spacing != 0 and p != to_pos:
			i += 1
			continue
		brushes.erase_at(img, p, size_px)
		i += 1


func _plot_hard(img: Image, center: Vector2i, color: Color, size_px: int) -> void:
	var half := size_px / 2
	for y in range(center.y - half, center.y - half + size_px):
		for x in range(center.x - half, center.x - half + size_px):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			img.set_pixel(x, y, color)


func _bresenham(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var x0 := a.x
	var y0 := a.y
	var x1 := b.x
	var y1 := b.y
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	while true:
		out.append(Vector2i(x0, y0))
		if x0 == x1 and y0 == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
	return out


func _colors_close(a: Color, b: Color) -> bool:
	return is_equal_approx(a.r, b.r) and is_equal_approx(a.g, b.g) and is_equal_approx(a.b, b.b) and is_equal_approx(a.a, b.a)
