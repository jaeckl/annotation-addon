@Controller
@SceneScoped
@Component
class_name PaintColorController
extends RefCounted

## Color1/Color2 tiles + swatch grid under the tool strip (P8).

@Inject var view: PaintShellView
@Inject var model: PaintColorModel
@Inject var colors: PaintColorState
@Inject var shapes: PaintShapeEditor
@Inject var screens: ScreenHost

@Bind var color1_button: Button
@Bind var color2_button: Button
@Bind var swap_colors_button: Button
@Bind var palette_grid: GridContainer


@Ready
func arm() -> void:
	Bindings.on(color1_button.pressed).to(_edit_color1)
	Bindings.on(color2_button.pressed).to(_edit_color2)
	Bindings.on(swap_colors_button.pressed).to(_swap)
	_build_palette()
	_sync()
	if colors != null:
		colors.colors_changed.connect(_on_colors)
	screens.show(view)


func _on_colors() -> void:
	_sync()
	if shapes != null:
		shapes.sync_colors_from_state()


func _edit_color1() -> void:
	colors.set_edit_target(PaintColorState.EditTarget.COLOR1)
	_sync()


func _edit_color2() -> void:
	colors.set_edit_target(PaintColorState.EditTarget.COLOR2)
	_sync()


func _swap() -> void:
	colors.swap()


func _pick_swatch(color: Color) -> void:
	colors.set_active_color(color)


func _build_palette() -> void:
	if palette_grid == null or colors == null:
		return
	for child in palette_grid.get_children():
		child.queue_free()
	for c in colors.palette:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(22, 22)
		btn.tooltip_text = c.to_html(false)
		var style := StyleBoxFlat.new()
		style.bg_color = c
		style.set_border_width_all(1)
		style.border_color = Color(0.2, 0.2, 0.2)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		var captured := c
		btn.pressed.connect(_pick_swatch.bind(captured))
		palette_grid.add_child(btn)


func _sync() -> void:
	if model == null or colors == null:
		return
	model.color1 = colors.color1
	model.color2 = colors.color2
	model.edit_color1 = colors.edit_target == PaintColorState.EditTarget.COLOR1
	model.status_hex = colors.active_color().to_html(false)
	_style_swatch(color1_button, colors.color1, model.edit_color1)
	_style_swatch(color2_button, colors.color2, not model.edit_color1)


func _style_swatch(btn: Button, color: Color, selected: bool) -> void:
	if btn == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_border_width_all(3 if selected else 1)
	style.border_color = Color(0.1, 0.45, 0.9) if selected else Color(0.25, 0.25, 0.25)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
