extends GutTest

## NoticeHost queue + NoticeUiBridge → Ui.


var box: IOCContainer
var host: NoticeHost
var ui: Ui
var root: UiRoot
var events: EventPublisher


func before_each() -> void:
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	host = box.resolve(NoticeHost) as NoticeHost
	ui = box.resolve(Ui) as Ui
	root = box.resolve(UiRoot) as UiRoot
	events = box.resolve(EventPublisher) as EventPublisher
	assert_not_null(host)
	assert_not_null(ui)
	assert_not_null(root)
	assert_not_null(events)
	assert_not_null(box.resolve(NoticeUiBridge))
	var guard := 0
	while (not root.is_inside_tree()) and guard < 60:
		await get_tree().process_frame
		guard += 1
	assert_true(root.is_inside_tree())
	ui.fallbacks = {
		"notice.hi": "Hello %s",
		"notice.bad": "Broken",
		"notice.retry": "Retry",
	}


func after_each() -> void:
	if box != null:
		box.shutdown()
	box = null
	host = null
	ui = null
	root = null
	events = null


func test_host_replace_group() -> void:
	var first := UserNotice.toast("notice.hi", ["one"], 30.0)
	first.replace_group = &"g"
	host.accept(first)
	assert_eq(host.list().size(), 1)
	var second := UserNotice.toast("notice.hi", ["two"], 30.0)
	second.replace_group = &"g"
	host.accept(second)
	assert_eq(host.list().size(), 1)
	assert_eq((host.list()[0] as UserNotice).args, ["two"])


func test_host_ttl_expires() -> void:
	var notice := UserNotice.toast("notice.hi", ["x"], 1.0)
	host.accept(notice)
	assert_eq(host.list().size(), 1)
	host.tick(1.5)
	assert_eq(host.list().size(), 0)


func test_publish_shows_toast_via_bridge() -> void:
	var notice := UserNotice.toast("notice.hi", ["world"], 30.0)
	notice.replace_group = &"demo"
	events.publish(notice)
	await get_tree().process_frame
	assert_eq(host.list().size(), 1)
	assert_eq(root.get_child_count(), 1)
	var toast := root.get_child(0) as UiToast
	assert_not_null(toast)
	assert_eq(toast.message_text(), "Hello world")


func test_modal_action_clears_host_group() -> void:
	var actions: Array = [
		NoticeAction.make(&"retry", "notice.retry", true),
	]
	var notice := UserNotice.modal("notice.bad", actions)
	notice.replace_group = &"save"
	events.publish(notice)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(host.list().size(), 1)
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		var dialog: UiDialog = null
		for child in root.get_children():
			if child is UiDialog:
				dialog = child as UiDialog
				break
		assert_not_null(dialog)
		var button := _find_button(dialog, "Retry")
		assert_not_null(button)
		button.pressed.emit()
	)
	await get_tree().create_timer(0.2).timeout
	assert_eq(host.list().size(), 0)


func _find_button(node: Node, label: String) -> Button:
	if node is Button and (node as Button).text == label:
		return node as Button
	for child in node.get_children():
		var found := _find_button(child, label)
		if found != null:
			return found
	return null
