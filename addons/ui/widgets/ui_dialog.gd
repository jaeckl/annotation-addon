class_name UiDialog
extends Control

## Modal title/body + N action buttons. Dims the rest of the screen.

signal finished(action_id: StringName)

var _closed := false
var _title: Label
var _body: Label
var _buttons: HBoxContainer
var _built := false


func _init() -> void:
	_build()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func body_text() -> String:
	return _body.text if _body != null else ""


func setup(title_text: String, body_text: String, actions: Array, labels: Dictionary) -> void:
	_build()
	if title_text.is_empty():
		_title.visible = false
	else:
		_title.visible = true
		_title.text = title_text
	_body.text = body_text
	for child in _buttons.get_children():
		child.queue_free()
	if actions.is_empty():
		var fallback := Button.new()
		fallback.text = String(labels.get(&"ok", "OK"))
		fallback.pressed.connect(func() -> void: _finish(&"ok"))
		_buttons.add_child(fallback)
		return
	for item in actions:
		var action := item as UiAction
		if action == null:
			continue
		var button := Button.new()
		var label := String(labels.get(action.id, ""))
		if label.is_empty():
			label = action.key if not action.key.is_empty() else String(action.id)
		button.text = label
		var action_id := action.id
		button.pressed.connect(func() -> void: _finish(action_id))
		_buttons.add_child(button)
		if action.primary and is_inside_tree():
			button.call_deferred("grab_focus")


func _finish(action_id: StringName) -> void:
	if _closed:
		return
	_closed = true
	finished.emit(action_id)
	queue_free()


func _build() -> void:
	if _built:
		return
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.visible = false
	column.add_child(_title)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_body)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 8)
	column.add_child(_buttons)
