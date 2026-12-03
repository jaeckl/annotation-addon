class_name Ui
extends RefCounted

## Facade for toast / banner / dialog. Talks FormatRuntime keys. Never changes
## scenes — only chrome. Await dialog/confirm for local flows; present() for
## fire-and-forget (and optional Event publish on actions).
## Published by UiConfig unless a game product already exists.

@Inject var root: UiRoot
@Inject var events: EventPublisher

## Optional FormatRuntime fallback map (key → template).
var fallbacks: Dictionary = {}


func toast(key: String, args: Array = [], ttl: float = 4.0) -> void:
	present(UiPresentation.toast(key, args, ttl))


func banner(key: String, args: Array = []) -> void:
	present(UiPresentation.banner(key, args))


func dialog(key: String, actions: Array, args: Array = [], title_key: String = "") -> StringName:
	return await present_and_wait(UiPresentation.modal(key, actions, args, title_key))


func confirm(key: String, ok_id: StringName = &"ok", cancel_id: StringName = &"cancel", args: Array = [], title_key: String = "") -> StringName:
	var actions: Array = [
		UiAction.make(cancel_id, "ui.action.cancel"),
		UiAction.make(ok_id, "ui.action.ok", true),
	]
	return await dialog(key, actions, args, title_key)


func present(presentation: UiPresentation) -> void:
	if presentation == null:
		push_error("Ui: present needs a UiPresentation.")
		return
	if not _root_ready():
		push_error("Ui: UiRoot is not ready.")
		return
	match presentation.kind:
		UiPresentation.Kind.TOAST:
			_open_toast(presentation)
		UiPresentation.Kind.BANNER:
			_open_banner(presentation)
		UiPresentation.Kind.MODAL:
			_open_dialog(presentation)
		_:
			push_error("Ui: unknown presentation kind.")


func present_and_wait(presentation: UiPresentation) -> StringName:
	if presentation == null:
		push_error("Ui: present_and_wait needs a UiPresentation.")
		return &""
	if not _root_ready():
		push_error("Ui: UiRoot is not ready.")
		return &""
	var widget: Node
	match presentation.kind:
		UiPresentation.Kind.TOAST:
			widget = _open_toast(presentation)
		UiPresentation.Kind.BANNER:
			widget = _open_banner(presentation)
		UiPresentation.Kind.MODAL:
			widget = _open_dialog(presentation)
		_:
			push_error("Ui: unknown presentation kind.")
			return &""
	if widget == null or not widget.has_signal("finished"):
		return &""
	return await widget.finished


func clear_group(group: StringName) -> void:
	if root != null:
		root.clear_group(group)


func _root_ready() -> bool:
	return root != null and is_instance_valid(root)


func _open_toast(presentation: UiPresentation) -> Node:
	var widget := _make_toast()
	root.add_child(widget)
	root.track(presentation.replace_group, widget)
	root.remember_toast(widget)
	var action := _first_action(presentation.actions)
	widget.setup(_text(presentation.key, presentation.args), presentation.ttl_sec, action, _action_label(action))
	_wire_finished(presentation, widget)
	return widget


func _open_banner(presentation: UiPresentation) -> Node:
	var widget := _make_banner()
	root.add_child(widget)
	root.track(presentation.replace_group, widget)
	root.set_banner(widget)
	var action := _first_action(presentation.actions)
	widget.setup(_text(presentation.key, presentation.args), action, _action_label(action))
	_wire_finished(presentation, widget)
	return widget


func _open_dialog(presentation: UiPresentation) -> Node:
	var widget := _make_dialog()
	root.add_child(widget)
	root.track(presentation.replace_group, widget)
	var labels := {}
	for item in presentation.actions:
		var action := item as UiAction
		if action == null:
			continue
		labels[action.id] = _action_label(action)
	if not labels.has(&"ok"):
		labels[&"ok"] = _text("ui.action.ok", [])
	widget.setup(_text(presentation.title_key, presentation.args), _text(presentation.key, presentation.args), presentation.actions, labels)
	_wire_finished(presentation, widget)
	return widget


func _wire_finished(presentation: UiPresentation, widget: Node) -> void:
	if widget == null or not widget.has_signal("finished"):
		return
	widget.finished.connect(func(action_id: StringName) -> void:
		_on_action(presentation, action_id)
	, CONNECT_ONE_SHOT)


func _on_action(presentation: UiPresentation, action_id: StringName) -> void:
	var chosen: UiAction = null
	for item in presentation.actions:
		var action := item as UiAction
		if action != null and action.id == action_id:
			chosen = action
			break
	if chosen != null and chosen.event != null and events != null:
		events.publish(chosen.event)
	if events != null:
		var taken := UiActionTaken.new()
		taken.action_id = action_id
		taken.presentation_id = presentation.id
		taken.replace_group = presentation.replace_group
		events.publish(taken)


func _text(key: String, args: Array) -> String:
	if key.is_empty():
		return ""
	var map := fallbacks.duplicate()
	_default_fallbacks(map)
	return FormatRuntime.format(key, args, map)


func _action_label(action: UiAction) -> String:
	if action == null:
		return ""
	if action.key.is_empty():
		return String(action.id)
	return _text(action.key, [])


func _first_action(actions: Array) -> UiAction:
	for item in actions:
		var action := item as UiAction
		if action != null:
			return action
	return null


func _default_fallbacks(map: Dictionary) -> void:
	if not map.has("ui.action.ok"):
		map["ui.action.ok"] = "OK"
	if not map.has("ui.action.cancel"):
		map["ui.action.cancel"] = "Cancel"


func _make_toast() -> UiToast:
	if root.toast_scene != null:
		var node := root.toast_scene.instantiate()
		if node is UiToast:
			return node as UiToast
		push_error("Ui: toast_scene must instantiate UiToast.")
		if node is Node:
			(node as Node).queue_free()
	return UiToast.new()


func _make_banner() -> UiBanner:
	if root.banner_scene != null:
		var node := root.banner_scene.instantiate()
		if node is UiBanner:
			return node as UiBanner
		push_error("Ui: banner_scene must instantiate UiBanner.")
		if node is Node:
			(node as Node).queue_free()
	return UiBanner.new()


func _make_dialog() -> UiDialog:
	if root.dialog_scene != null:
		var node := root.dialog_scene.instantiate()
		if node is UiDialog:
			return node as UiDialog
		push_error("Ui: dialog_scene must instantiate UiDialog.")
		if node is Node:
			(node as Node).queue_free()
	return UiDialog.new()
