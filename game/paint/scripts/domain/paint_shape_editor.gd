@Component
@Eager
class_name PaintShapeEditor
extends RefCounted

## Draft shapes with move/resize handles until deselect (P4). Live recolor (P9).

enum Handle {
	NONE,
	MOVE,
	N,
	S,
	E,
	W,
	NE,
	NW,
	SE,
	SW,
	A,
	B,
}

const HANDLE_PX := 6

@Inject var document: PaintDocument
@Inject var colors: PaintColorState
@Inject var tools: PaintToolState
@Inject var undo: PaintUndoStack

var _drag_handle: Handle = Handle.NONE
var _drag_start: Vector2i = Vector2i.ZERO
var _draft_at_drag: Dictionary = {}


func begin_create(start: Vector2i) -> void:
	var draft := {
		"kind": int(tools.shape_kind if tools else PaintToolState.ShapeKind.RECT),
		"a": start,
		"b": start,
		"outline_color": colors.color1 if colors else Color.BLACK,
		"fill_color": colors.color2 if colors else Color.WHITE,
		"outline_mode": int(tools.outline_mode if tools else PaintToolState.OutlineMode.SOLID),
		"fill_mode": int(tools.fill_mode if tools else PaintToolState.FillMode.NONE),
		"stroke_width": tools.brush_size if tools else 3,
	}
	tools.set_shape_draft(draft)
	_drag_handle = Handle.SE
	_drag_start = start
	_draft_at_drag = draft.duplicate(true)


func update_create(pos: Vector2i, shift_constrain: bool = false) -> void:
	if tools == null or not tools.has_shape_draft():
		return
	var draft := tools.shape_draft.duplicate(true)
	var a: Vector2i = draft["a"]
	var b := pos
	if shift_constrain and int(draft["kind"]) != int(PaintToolState.ShapeKind.LINE):
		var d := b - a
		var m := maxi(absi(d.x), absi(d.y))
		b = a + Vector2i(m if d.x >= 0 else -m, m if d.y >= 0 else -m)
	draft["b"] = b
	_sync_live_colors(draft)
	tools.set_shape_draft(draft)


func hit_test(pos: Vector2i) -> Handle:
	if tools == null or not tools.has_shape_draft():
		return Handle.NONE
	var draft := tools.shape_draft
	if int(draft.get("kind", 0)) == int(PaintToolState.ShapeKind.LINE):
		var a: Vector2i = draft["a"]
		var b: Vector2i = draft["b"]
		if _near(pos, a):
			return Handle.A
		if _near(pos, b):
			return Handle.B
		if _near_segment(pos, a, b):
			return Handle.MOVE
		return Handle.NONE
	var rect := _aabb(draft)
	var corners := {
		Handle.NW: rect.position,
		Handle.NE: Vector2i(rect.end.x, rect.position.y),
		Handle.SW: Vector2i(rect.position.x, rect.end.y),
		Handle.SE: rect.end,
		Handle.N: Vector2i(rect.position.x + rect.size.x / 2, rect.position.y),
		Handle.S: Vector2i(rect.position.x + rect.size.x / 2, rect.end.y),
		Handle.W: Vector2i(rect.position.x, rect.position.y + rect.size.y / 2),
		Handle.E: Vector2i(rect.end.x, rect.position.y + rect.size.y / 2),
	}
	for h in corners.keys():
		if _near(pos, corners[h]):
			return h as Handle
	if rect.has_point(pos):
		return Handle.MOVE
	return Handle.NONE


func begin_handle_drag(handle: Handle, pos: Vector2i) -> void:
	_drag_handle = handle
	_drag_start = pos
	_draft_at_drag = tools.shape_draft.duplicate(true) if tools else {}


func apply_handle_drag(pos: Vector2i) -> void:
	if tools == null or _draft_at_drag.is_empty() or _drag_handle == Handle.NONE:
		return
	var draft := _draft_at_drag.duplicate(true)
	var delta := pos - _drag_start
	if int(draft.get("kind", 0)) == int(PaintToolState.ShapeKind.LINE):
		match _drag_handle:
			Handle.A:
				draft["a"] = Vector2i(_draft_at_drag["a"]) + delta
			Handle.B:
				draft["b"] = Vector2i(_draft_at_drag["b"]) + delta
			Handle.MOVE:
				draft["a"] = Vector2i(_draft_at_drag["a"]) + delta
				draft["b"] = Vector2i(_draft_at_drag["b"]) + delta
			_:
				pass
	else:
		var rect := _aabb(_draft_at_drag)
		match _drag_handle:
			Handle.MOVE:
				rect.position += delta
			Handle.N:
				rect.position.y += delta.y
				rect.size.y -= delta.y
			Handle.S:
				rect.size.y += delta.y
			Handle.W:
				rect.position.x += delta.x
				rect.size.x -= delta.x
			Handle.E:
				rect.size.x += delta.x
			Handle.NW:
				rect.position += delta
				rect.size -= delta
			Handle.NE:
				rect.position.y += delta.y
				rect.size.x += delta.x
				rect.size.y -= delta.y
			Handle.SW:
				rect.position.x += delta.x
				rect.size.x -= delta.x
				rect.size.y += delta.y
			Handle.SE:
				rect.size += delta
			_:
				pass
		if rect.size.x < 1:
			rect.size.x = 1
		if rect.size.y < 1:
			rect.size.y = 1
		draft["a"] = rect.position
		draft["b"] = rect.end
	_sync_live_colors(draft)
	tools.set_shape_draft(draft)


func end_drag() -> void:
	_drag_handle = Handle.NONE
	_draft_at_drag = {}


func sync_colors_from_state() -> void:
	## P9: live recolor while draft selected.
	if tools == null or not tools.has_shape_draft() or colors == null:
		return
	var draft := tools.shape_draft.duplicate(true)
	_sync_live_colors(draft)
	tools.set_shape_draft(draft)


func commit_to_layer() -> bool:
	if tools == null or not tools.has_shape_draft() or document == null:
		return false
	var layer := document.active_layer()
	if layer == null or layer.image == null:
		return false
	var before := layer.image.duplicate()
	_rasterize(layer.image, tools.shape_draft)
	document.mark_dirty()
	if undo != null:
		undo.push_already_done(PaintCommand.LayerImageCommand.new(layer.id, before, layer.image))
	tools.clear_shape_draft()
	end_drag()
	return true


func cancel() -> void:
	if tools != null:
		tools.clear_shape_draft()
	end_drag()


func add_shape(kind: String, x0: int, y0: int, x1: int, y1: int, commit: bool = true) -> Dictionary:
	var kind_enum := PaintToolState.ShapeKind.RECT
	match kind.to_lower():
		"line":
			kind_enum = PaintToolState.ShapeKind.LINE
		"ellipse", "oval":
			kind_enum = PaintToolState.ShapeKind.ELLIPSE
		"rounded_rect", "roundrect":
			kind_enum = PaintToolState.ShapeKind.ROUNDED_RECT
		_:
			kind_enum = PaintToolState.ShapeKind.RECT
	if tools != null:
		tools.shape_kind = kind_enum
		tools.tool = PaintToolState.Tool.SHAPE
	var draft := {
		"kind": int(kind_enum),
		"a": Vector2i(x0, y0),
		"b": Vector2i(x1, y1),
		"outline_color": colors.color1 if colors else Color.BLACK,
		"fill_color": colors.color2 if colors else Color.WHITE,
		"outline_mode": int(tools.outline_mode if tools else PaintToolState.OutlineMode.SOLID),
		"fill_mode": int(tools.fill_mode if tools else PaintToolState.FillMode.NONE),
		"stroke_width": tools.brush_size if tools else 3,
	}
	tools.set_shape_draft(draft)
	if commit:
		commit_to_layer()
		return {"ok": true, "committed": true}
	return {"ok": true, "committed": false, "draft": true}


func _sync_live_colors(draft: Dictionary) -> void:
	if colors == null:
		return
	draft["outline_color"] = colors.color1
	draft["fill_color"] = colors.color2
	if tools != null:
		draft["outline_mode"] = int(tools.outline_mode)
		draft["fill_mode"] = int(tools.fill_mode)
		draft["stroke_width"] = tools.brush_size


func _aabb(draft: Dictionary) -> Rect2i:
	var a: Vector2i = draft["a"]
	var b: Vector2i = draft["b"]
	var pos := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var endp := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	return Rect2i(pos, endp - pos)


func _near(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) <= HANDLE_PX and absi(a.y - b.y) <= HANDLE_PX


func _near_segment(p: Vector2i, a: Vector2i, b: Vector2i) -> bool:
	var pa := Vector2(p)
	var aa := Vector2(a)
	var bb := Vector2(b)
	var ab := bb - aa
	var t := 0.0 if ab.length_squared() < 0.001 else clampf((pa - aa).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return pa.distance_to(aa + ab * t) <= float(HANDLE_PX)


func _rasterize(img: Image, draft: Dictionary) -> void:
	var kind: int = int(draft.get("kind", 0))
	var outline: Color = draft.get("outline_color", Color.BLACK)
	var fill: Color = draft.get("fill_color", Color.WHITE)
	var outline_mode: int = int(draft.get("outline_mode", 0))
	var fill_mode: int = int(draft.get("fill_mode", 1))
	var width: int = int(draft.get("stroke_width", 3))
	var a: Vector2i = draft["a"]
	var b: Vector2i = draft["b"]
	if kind == int(PaintToolState.ShapeKind.LINE):
		_draw_line(img, a, b, outline if outline_mode == int(PaintToolState.OutlineMode.SOLID) else Color(0, 0, 0, 0), width)
		return
	var rect := _aabb(draft)
	if fill_mode == int(PaintToolState.FillMode.SOLID):
		match kind:
			int(PaintToolState.ShapeKind.ELLIPSE):
				_fill_ellipse(img, rect, fill)
			int(PaintToolState.ShapeKind.ROUNDED_RECT):
				_fill_rounded(img, rect, fill, mini(12, mini(rect.size.x, rect.size.y) / 3))
			_:
				_fill_rect(img, rect, fill)
	if outline_mode == int(PaintToolState.OutlineMode.SOLID):
		match kind:
			int(PaintToolState.ShapeKind.ELLIPSE):
				_stroke_ellipse(img, rect, outline, width)
			int(PaintToolState.ShapeKind.ROUNDED_RECT):
				_stroke_rounded(img, rect, outline, width, mini(12, mini(rect.size.x, rect.size.y) / 3))
			_:
				_stroke_rect(img, rect, outline, width)


func _draw_line(img: Image, a: Vector2i, b: Vector2i, color: Color, width: int) -> void:
	if color.a <= 0.0:
		return
	var points := _bresenham(a, b)
	var half := width / 2
	for p in points:
		for y in range(p.y - half, p.y - half + width):
			for x in range(p.x - half, p.x - half + width):
				_blend_pixel(img, x, y, color)


func _fill_rect(img: Image, rect: Rect2i, color: Color) -> void:
	for y in range(rect.position.y, rect.end.y + 1):
		for x in range(rect.position.x, rect.end.x + 1):
			_blend_pixel(img, x, y, color)


func _stroke_rect(img: Image, rect: Rect2i, color: Color, width: int) -> void:
	for i in width:
		var r := Rect2i(rect.position - Vector2i(i, i), rect.size + Vector2i(i * 2, i * 2))
		for x in range(r.position.x, r.end.x + 1):
			_blend_pixel(img, x, r.position.y, color)
			_blend_pixel(img, x, r.end.y, color)
		for y in range(r.position.y, r.end.y + 1):
			_blend_pixel(img, r.position.x, y, color)
			_blend_pixel(img, r.end.x, y, color)


func _fill_ellipse(img: Image, rect: Rect2i, color: Color) -> void:
	var cx := rect.position.x + rect.size.x * 0.5
	var cy := rect.position.y + rect.size.y * 0.5
	var rx := maxf(0.5, rect.size.x * 0.5)
	var ry := maxf(0.5, rect.size.y * 0.5)
	for y in range(rect.position.y, rect.end.y + 1):
		for x in range(rect.position.x, rect.end.x + 1):
			var nx := (x - cx) / rx
			var ny := (y - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				_blend_pixel(img, x, y, color)


func _stroke_ellipse(img: Image, rect: Rect2i, color: Color, width: int) -> void:
	var cx := rect.position.x + rect.size.x * 0.5
	var cy := rect.position.y + rect.size.y * 0.5
	var rx := maxf(0.5, rect.size.x * 0.5)
	var ry := maxf(0.5, rect.size.y * 0.5)
	var outer := 1.0
	var inner := maxf(0.0, 1.0 - (float(width) / mini(rx, ry)))
	for y in range(rect.position.y - width, rect.end.y + 1 + width):
		for x in range(rect.position.x - width, rect.end.x + 1 + width):
			var nx := (x - cx) / rx
			var ny := (y - cy) / ry
			var d := nx * nx + ny * ny
			if d <= outer * outer and d >= inner * inner:
				_blend_pixel(img, x, y, color)


func _fill_rounded(img: Image, rect: Rect2i, color: Color, radius: int) -> void:
	for y in range(rect.position.y, rect.end.y + 1):
		for x in range(rect.position.x, rect.end.x + 1):
			if _in_rounded(Vector2i(x, y), rect, radius):
				_blend_pixel(img, x, y, color)


func _stroke_rounded(img: Image, rect: Rect2i, color: Color, width: int, radius: int) -> void:
	for i in width:
		var r := Rect2i(rect.position - Vector2i(i, i), rect.size + Vector2i(i * 2, i * 2))
		for y in range(r.position.y, r.end.y + 1):
			for x in range(r.position.x, r.end.x + 1):
				if _in_rounded(Vector2i(x, y), r, radius + i) and not _in_rounded(Vector2i(x, y), Rect2i(r.position + Vector2i(1, 1), r.size - Vector2i(2, 2)), maxi(0, radius + i - 1)):
					_blend_pixel(img, x, y, color)


func _in_rounded(p: Vector2i, rect: Rect2i, radius: int) -> bool:
	if not rect.has_point(p) and not (p.x >= rect.position.x and p.x <= rect.end.x and p.y >= rect.position.y and p.y <= rect.end.y):
		# Rect2i.has_point excludes end; use inclusive.
		pass
	if p.x < rect.position.x or p.y < rect.position.y or p.x > rect.end.x or p.y > rect.end.y:
		return false
	var r := maxi(0, radius)
	var local := p - rect.position
	var w := rect.size.x
	var h := rect.size.y
	if local.x >= r and local.x <= w - r:
		return true
	if local.y >= r and local.y <= h - r:
		return true
	var corners := [
		Vector2(r, r),
		Vector2(w - r, r),
		Vector2(r, h - r),
		Vector2(w - r, h - r),
	]
	var pt := Vector2(local)
	for c in corners:
		if pt.distance_to(c) <= float(r):
			# only the corner quadrant nearest this corner
			if (pt.x < r or pt.x > w - r) and (pt.y < r or pt.y > h - r):
				return pt.distance_to(c) <= float(r)
	return local.x >= r and local.x <= w - r and local.y >= 0 and local.y <= h


func _blend_pixel(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if color.a <= 0.0:
		return
	var under := img.get_pixel(x, y)
	img.set_pixel(x, y, under.blend(color))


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
