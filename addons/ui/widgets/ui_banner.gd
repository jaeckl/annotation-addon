class_name UiBanner
extends PanelContainer

## Top strip notice. Stays until dismissed or replaced.

signal finished(action_id: StringName)

var _closed := false
var _message: Label
var _action_button: Button
var _dismiss: Button
var _action_id: StringName = &"dismiss"
var _built := false


func _init() -> void:
	_build()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func message_text() -> String:
	return _message.text if _message != null else ""


func setup(text: String, action: UiAction = null, action_label: String = "") -> void:
	_build()
	_message.text = text
	if action == null:
		_action_button.visible = false
		return
	_action_id = action.id
	_action_button.text = action_label if not action_label.is_empty() else String(action.id)
	_action_button.visible = true


func _on_action() -> void:
	_finish(_action_id)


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
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 48.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)
	_message = Label.new()
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_message)
	_action_button = Button.new()
	_action_button.visible = false
	_action_button.pressed.connect(_on_action)
	row.add_child(_action_button)
	_dismiss = Button.new()
	_dismiss.text = "×"
	_dismiss.pressed.connect(func() -> void: _finish(&"dismiss"))
	row.add_child(_dismiss)
