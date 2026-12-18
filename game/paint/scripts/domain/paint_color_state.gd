@Component
@Eager
class_name PaintColorState
extends RefCounted

## Color1 / Color2 with edit target and fixed swatch palette.

enum EditTarget {
	COLOR1,
	COLOR2,
}

signal colors_changed

var color1: Color = Color.BLACK
var color2: Color = Color.WHITE
var edit_target: EditTarget = EditTarget.COLOR1
var palette: PackedColorArray = PackedColorArray([
	Color.BLACK, Color.WHITE, Color(0.5, 0.5, 0.5), Color(0.75, 0.75, 0.75),
	Color.RED, Color.ORANGE, Color.YELLOW, Color.GREEN,
	Color.CYAN, Color.BLUE, Color.PURPLE, Color.MAGENTA,
	Color(0.55, 0.27, 0.07), Color(0.2, 0.4, 0.2), Color(0.1, 0.2, 0.5), Color(0.9, 0.75, 0.6),
])


func active_color() -> Color:
	return color1 if edit_target == EditTarget.COLOR1 else color2


func set_active_color(color: Color) -> void:
	if edit_target == EditTarget.COLOR1:
		color1 = color
	else:
		color2 = color
	colors_changed.emit()


func set_color1(color: Color) -> void:
	color1 = color
	colors_changed.emit()


func set_color2(color: Color) -> void:
	color2 = color
	colors_changed.emit()


func set_edit_target(target: EditTarget) -> void:
	edit_target = target
	colors_changed.emit()


func swap() -> void:
	var tmp := color1
	color1 = color2
	color2 = tmp
	colors_changed.emit()


func color_for_button(right: bool) -> Color:
	return color2 if right else color1
