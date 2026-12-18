@Component
@Eager
class_name PaintBrushCatalog
extends RefCounted

## Built-in round/square stamps + PNG-loadable alpha masks.

var _brushes: Dictionary = {}


@Ready
func boot() -> void:
	_register_builtin("round", "res://game/paint/brushes/round.png")
	_register_builtin("square", "res://game/paint/brushes/square.png")


func has_brush(id: String) -> bool:
	return _brushes.has(id)


func brush_ids() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for key in _brushes.keys():
		ids.append(String(key))
	ids.sort()
	return ids


func get_stamp(id: String) -> Image:
	if not _brushes.has(id):
		id = "round"
	return (_brushes.get(id) as Image).duplicate()


func load_png(path: String) -> String:
	if path.is_empty():
		return ""
	var img := Image.new()
	var err := img.load(path)
	if err != OK:
		push_error("Paint: failed to load brush PNG %s (%s)." % [path, error_string(err)])
		return ""
	img = _normalize_mask(img)
	var id := "png:%s" % path.get_file().get_basename()
	var n := 1
	var base := id
	while _brushes.has(id):
		id = "%s_%d" % [base, n]
		n += 1
	_brushes[id] = img
	return id


func stamp_at(target: Image, stamp: Image, center: Vector2i, tint: Color, size_px: int) -> Rect2i:
	if target == null or stamp == null:
		return Rect2i()
	var footprint := stamp.duplicate()
	var dim := maxi(1, size_px)
	footprint.resize(dim, dim, Image.INTERPOLATE_BILINEAR)
	var half := dim / 2
	var origin := Vector2i(center.x - half, center.y - half)
	var dirty := Rect2i(origin, Vector2i(dim, dim))
	for y in dim:
		for x in dim:
			var mask: Color = footprint.get_pixel(x, y)
			if mask.a <= 0.001:
				continue
			var px := origin.x + x
			var py := origin.y + y
			if px < 0 or py < 0 or px >= target.get_width() or py >= target.get_height():
				continue
			var color := tint
			color.a *= mask.a
			if color.a <= 0.0:
				continue
			var under := target.get_pixel(px, py)
			target.set_pixel(px, py, under.blend(color))
	return dirty.intersection(Rect2i(Vector2i.ZERO, target.get_size()))


func erase_at(target: Image, center: Vector2i, size_px: int) -> Rect2i:
	## P2: clear alpha on content layers.
	if target == null:
		return Rect2i()
	var dim := maxi(1, size_px)
	var half := dim / 2
	var origin := Vector2i(center.x - half, center.y - half)
	var dirty := Rect2i(origin, Vector2i(dim, dim))
	var r2 := (dim * 0.5) * (dim * 0.5)
	for y in dim:
		for x in dim:
			var dx := x - half + 0.5
			var dy := y - half + 0.5
			if dx * dx + dy * dy > r2:
				continue
			var px := origin.x + x
			var py := origin.y + y
			if px < 0 or py < 0 or px >= target.get_width() or py >= target.get_height():
				continue
			target.set_pixel(px, py, Color(0, 0, 0, 0))
	return dirty.intersection(Rect2i(Vector2i.ZERO, target.get_size()))


func _register_builtin(id: String, path: String) -> void:
	var img := Image.new()
	var err := img.load(path)
	if err != OK:
		# Procedural fallback if import missing.
		img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		if id == "square":
			for y in range(2, 30):
				for x in range(2, 30):
					img.set_pixel(x, y, Color.WHITE)
		else:
			var c := Vector2(15.5, 15.5)
			for y in 32:
				for x in 32:
					if Vector2(x, y).distance_to(c) <= 14.5:
						img.set_pixel(x, y, Color.WHITE)
	else:
		img = _normalize_mask(img)
	_brushes[id] = img


func _normalize_mask(img: Image) -> Image:
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var out := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			var a := maxf(p.a, (p.r + p.g + p.b) / 3.0)
			out.set_pixel(x, y, Color(1, 1, 1, a))
	return out
