@Component
@Eager
class_name PaintToolState
extends RefCounted

## Active tool + brush/shape modes. Shape draft stays editable until deselect (P4).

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

var tool: Tool = Tool.PENCIL
var brush_id: String = "round"
var brush_size: int = 3
var shape_kind: ShapeKind = ShapeKind.RECT
var outline_mode: OutlineMode = OutlineMode.SOLID
var fill_mode: FillMode = FillMode.NONE
var shape_draft: Dictionary = {}
var zoom: float = 1.0


@Inject var settings: PaintSettings


@Ready
func boot() -> void:
	if settings != null:
		brush_size = settings.default_brush_size


func set_tool(next: Tool) -> void:
	if tool == next:
		return
	if tool == Tool.SHAPE and next != Tool.SHAPE:
		# Deselect / tool change commits elsewhere; clear draft selection here only if cancelled.
		pass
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
