@Component
@Eager
class_name PaintColorState
extends RefCounted

## Color1 / Color2 with edit target, swatch palette, and optional indexed lock.

enum EditTarget {
	COLOR1,
	COLOR2,
}

signal colors_changed

var color1: Color = Color.BLACK
var color2: Color = Color.WHITE
var edit_target: EditTarget = EditTarget.COLOR1
var palette_lock: bool = false
var palette: PackedColorArray = PackedColorArray([
	Color.BLACK, Color.WHITE, Color(0.5, 0.5, 0.5), Color(0.75, 0.75, 0.75),
	Color.RED, Color.ORANGE, Color.YELLOW, Color.GREEN,
	Color.CYAN, Color.BLUE, Color.PURPLE, Color.MAGENTA,
	Color(0.55, 0.27, 0.07), Color(0.2, 0.4, 0.2), Color(0.1, 0.2, 0.5), Color(0.9, 0.75, 0.6),
])


func active_color() -> Color:
	return color1 if edit_target == EditTarget.COLOR1 else color2


func set_palette_lock(on: bool) -> void:
	if palette_lock == on:
		return
	palette_lock = on
	if palette_lock:
		color1 = quantize(color1)
		color2 = quantize(color2)
	colors_changed.emit()


func set_active_color(color: Color) -> void:
	var next := _maybe_lock(color)
	if edit_target == EditTarget.COLOR1:
		color1 = next
	else:
		color2 = next
	colors_changed.emit()


func set_color1(color: Color) -> void:
	color1 = _maybe_lock(color)
	colors_changed.emit()


func set_color2(color: Color) -> void:
	color2 = _maybe_lock(color)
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


## Nearest palette RGB (keeps alpha). No-op when palette empty.
func quantize(color: Color) -> Color:
	if palette.is_empty():
		return color
	var best := palette[0]
	var best_d := _rgb_dist2(color, best)
	for i in range(1, palette.size()):
		var candidate: Color = palette[i]
		var d := _rgb_dist2(color, candidate)
		if d < best_d:
			best_d = d
			best = candidate
	return Color(best.r, best.g, best.b, color.a)


func _maybe_lock(color: Color) -> Color:
	return quantize(color) if palette_lock else color


func _rgb_dist2(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return dr * dr + dg * dg + db * db
