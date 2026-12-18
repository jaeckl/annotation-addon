@Component
@Eager
class_name PaintToolState
extends RefCounted

## Active tool + brush/shape modes + pixel-art helpers (grid/snap/zoom/onion).

enum Tool {
	PENCIL,
	BRUSH,
	ERASER,
	FILL,
	PICKER,
	SELECT_RECT,
	SHAPE,
	ZOOM,
}

enum ShapeKind {
	LINE,
	RECT,
	ROUNDED_RECT,
	ELLIPSE,
}

enum OutlineMode {
	SOLID,
	NONE,
}

enum FillMode {
	SOLID,
	NONE,
}

signal tool_changed
signal brush_changed
signal shape_draft_changed
signal pixel_art_changed

var tool: Tool = Tool.PENCIL
var brush_id: String = "round"
var brush_size: int = 3
var shape_kind: ShapeKind = ShapeKind.RECT
var outline_mode: OutlineMode = OutlineMode.SOLID
var fill_mode: FillMode = FillMode.NONE
var shape_draft: Dictionary = {}

## Display zoom factor (kept in sync with zoom_level).
var zoom: float = 1.0
## Nearest-neighbor integer zoom: 1, 2, 4, or 8.
var zoom_level: int = 1
var grid_visible: bool = false
var snap_enabled: bool = false
## Snap cell size in document pixels (1 = per-pixel, 2/4/8 = N×N blocks).
var snap_cell: int = 1
var onion_visible: bool = false
var onion_opacity: float = 0.35
var onion_image: Image = null
var onion_path: String = ""


@Inject var settings: PaintSettings


@Ready
func boot() -> void:
	if settings != null:
		brush_size = settings.default_brush_size
	_sync_zoom_float()


func set_tool(next: Tool) -> void:
	if tool == next:
		return
	tool = next
	tool_changed.emit()


func set_brush_size(size: int) -> void:
	brush_size = clampi(size, 1, 64)
	brush_changed.emit()


func set_brush_id(id: String) -> void:
	brush_id = id
	brush_changed.emit()


func set_shape_kind(kind: ShapeKind) -> void:
	shape_kind = kind
	tool = Tool.SHAPE
	tool_changed.emit()


func set_grid_visible(on: bool) -> void:
	if grid_visible == on:
		return
	grid_visible = on
	pixel_art_changed.emit()


func set_snap_enabled(on: bool) -> void:
	if snap_enabled == on:
		return
	snap_enabled = on
	pixel_art_changed.emit()


func set_snap_cell(cell: int) -> void:
	var next := _normalize_cell(cell)
	if snap_cell == next:
		return
	snap_cell = next
	pixel_art_changed.emit()


func set_zoom_level(level: int) -> void:
	var next := _normalize_zoom(level)
	if zoom_level == next:
		return
	zoom_level = next
	_sync_zoom_float()
	pixel_art_changed.emit()


func cycle_zoom(zoom_out: bool = false) -> void:
	var levels: Array[int] = [1, 2, 4, 8]
	var idx := levels.find(zoom_level)
	if idx < 0:
		idx = 0
	if zoom_out:
		idx = maxi(0, idx - 1)
	else:
		idx = mini(levels.size() - 1, idx + 1)
	set_zoom_level(levels[idx])


func set_onion_visible(on: bool) -> void:
	if onion_visible == on:
		return
	onion_visible = on
	pixel_art_changed.emit()


func set_onion_opacity(opacity: float) -> void:
	onion_opacity = clampf(opacity, 0.0, 1.0)
	pixel_art_changed.emit()


func set_onion_image(img: Image, path: String = "") -> void:
	onion_image = img.duplicate() if img != null else null
	onion_path = path
	pixel_art_changed.emit()


func clear_onion() -> void:
	onion_image = null
	onion_path = ""
	onion_visible = false
	pixel_art_changed.emit()


func load_onion_png(path: String) -> bool:
	if path.is_empty():
		return false
	var img := Image.new()
	var err := img.load(path)
	if err != OK:
		push_error("Paint: onion PNG load failed %s (%s)." % [path, error_string(err)])
		return false
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	set_onion_image(img, path)
	onion_visible = true
	pixel_art_changed.emit()
	return true


func set_onion_from_layer(layer: PaintLayer) -> bool:
	if layer == null or layer.image == null:
		return false
	set_onion_image(layer.image, "layer:%s" % layer.id)
	onion_visible = true
	pixel_art_changed.emit()
	return true


## Snap document pixel to the active cell grid when snap is on.
func snap_pixel(pos: Vector2i) -> Vector2i:
	if not snap_enabled:
		return pos
	var cell := maxi(1, snap_cell)
	return Vector2i(_snap_axis(pos.x, cell), _snap_axis(pos.y, cell))


func has_shape_draft() -> bool:
	return not shape_draft.is_empty()


func set_shape_draft(draft: Dictionary) -> void:
	shape_draft = draft.duplicate(true)
	shape_draft_changed.emit()


func clear_shape_draft() -> void:
	if shape_draft.is_empty():
		return
	shape_draft = {}
	shape_draft_changed.emit()


func tool_name() -> String:
	match tool:
		Tool.PENCIL:
			return "Pencil"
		Tool.BRUSH:
			return "Brush"
		Tool.ERASER:
			return "Eraser"
		Tool.FILL:
			return "Fill"
		Tool.PICKER:
			return "Picker"
		Tool.SELECT_RECT:
			return "Select"
		Tool.SHAPE:
			return "Shape"
		Tool.ZOOM:
			return "Zoom"
	return "Tool"


func _sync_zoom_float() -> void:
	zoom = float(zoom_level)


func _normalize_zoom(level: int) -> int:
	match level:
		2, 4, 8:
			return level
		_:
			return 1


func _normalize_cell(cell: int) -> int:
	match cell:
		2, 4, 8:
			return cell
		_:
			return 1


func _snap_axis(value: int, cell: int) -> int:
	if value < 0:
		return int(floor(float(value) / float(cell))) * cell
	return (value / cell) * cell
