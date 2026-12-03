extends GutTest

## Ui facade: toast / banner / dialog + IoC products.


var box: IOCContainer
var ui: Ui
var root: UiRoot


func before_each() -> void:
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	root = box.resolve(UiRoot) as UiRoot
	ui = box.resolve(Ui) as Ui
	assert_not_null(root)
	assert_not_null(ui)
	# Factory nodes attach deferred — wait until UiRoot is inside the tree.
	var guard := 0
	while (not root.is_inside_tree()) and guard < 60:
		await get_tree().process_frame
		guard += 1
	assert_true(root.is_inside_tree(), "UiRoot inside tree")
	ui.fallbacks = {
		"demo.hi": "Hello %s",
		"demo.body": "Something broke",
		"demo.title": "Error",
		"ui.action.retry": "Retry",
	}


func after_each() -> void:
	if box != null:
		box.shutdown()
	box = null
	ui = null
	root = null


func test_toast_shows_formatted_text() -> void:
	ui.toast("demo.hi", ["world"], 10.0)
	await get_tree().process_frame
	assert_eq(root.get_child_count(), 1)
	var toast := root.get_child(0) as UiToast
	assert_not_null(toast)
	await get_tree().process_frame
	assert_eq(toast.message_text(), "Hello world")


func test_toast_expires() -> void:
	ui.toast("demo.hi", ["x"], 1.0)
	await get_tree().process_frame
	assert_eq(root.get_child_count(), 1)
	var toast := root.get_child(0) as UiToast
	assert_not_null(toast)
	toast._process(1.5)
	await get_tree().process_frame
	assert_eq(root.get_child_count(), 0)


func test_banner_replace_group() -> void:
	var first := UiPresentation.banner("demo.hi", ["one"])
	first.replace_group = &"warn"
	ui.present(first)
	await get_tree().process_frame
	assert_eq(root.get_child_count(), 1)
	var second := UiPresentation.banner("demo.hi", ["two"])
	second.replace_group = &"warn"
	ui.present(second)
	await get_tree().process_frame
	assert_eq(root.get_child_count(), 1)
	var banner := root.get_child(0) as UiBanner
	assert_not_null(banner)
	await get_tree().process_frame
	assert_eq(banner.message_text(), "Hello two")


func test_dialog_await_returns_action() -> void:
	var actions: Array = [
		UiAction.make(&"cancel", "ui.action.cancel"),
		UiAction.make(&"retry", "ui.action.retry", true),
	]
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		var dialog := _find_dialog()
		assert_not_null(dialog)
		var retry := _find_button(dialog, "Retry")
		assert_not_null(retry)
		retry.pressed.emit()
	)
	var chosen: StringName = await ui.dialog("demo.body", actions, [], "demo.title")
	assert_eq(chosen, &"retry")


func test_confirm_defaults() -> void:
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		var dialog := _find_dialog()
		assert_not_null(dialog)
		var ok := _find_button(dialog, "OK")
		assert_not_null(ok)
		ok.pressed.emit()
	)
	var chosen: StringName = await ui.confirm("demo.body")
	assert_eq(chosen, &"ok")


func _find_dialog() -> UiDialog:
	for child in root.get_children():
		if child is UiDialog:
			return child as UiDialog
	return null


func _find_button(node: Node, label: String) -> Button:
	if node is Button and (node as Button).text == label:
		return node as Button
	for child in node.get_children():
		var found := _find_button(child, label)
		if found != null:
			return found
	return null
