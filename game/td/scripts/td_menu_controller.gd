@Controller
@SceneScoped
@Component
class_name TdMenuController
extends RefCounted

## Main-menu MVC. Structured model fields + TdFormat for status copy.

@Inject var view: TdMenuView
@Inject var model: TdMenuModel
@Inject var format: TdFormat
@Inject var runs: Runs
@Inject var slots: SaveSlots
@Inject var screens: ScreenHost
@Inject var events: EventPublisher

@Bind var status_label: Label
@Bind var new_game_button: Button
@Bind var continue_button: Button


@Ready
func arm() -> void:
	_refresh()
	Bindings.link(Bindings.text(status_label), model.status_text)
	Bindings.link(Bindings.property(continue_button, ^":disabled"), model.continue_disabled)
	Bindings.on(new_game_button.pressed).to(_new_game)
	Bindings.on(continue_button.pressed).to(_continue)
	screens.show(view)


func _refresh() -> void:
	if format == null:
		return
	if slots == null:
		model.ioc_ready = false
		model.has_save = false
		model.continue_disabled = true
		model.status_text = format.menu_no_ioc()
		return
	model.ioc_ready = true
	model.has_save = slots.has("td1")
	model.continue_disabled = not model.has_save
	model.status_text = format.menu_ready() if model.has_save else format.menu_empty()


func _new_game() -> void:
	if runs == null:
		return
	if runs.is_open():
		runs.end()
	if not runs.start():
		if format != null:
			model.status_text = format.menu_start_fail()
		_publish_menu_notice(TdFormat.KEY_MENU_START_FAIL, UserNotice.Severity.ERROR)
		return
	if slots != null:
		slots.pending_slot = ""
	_go_battle()


func _continue() -> void:
	if slots == null or not slots.has("td1"):
		model.has_save = false
		model.continue_disabled = true
		if format != null:
			model.status_text = format.menu_no_save()
		return
	slots.pending_slot = "td1"
	if runs != null and runs.is_open():
		runs.end()
	_go_battle()


func _go_battle() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	tree.paused = false
	tree.change_scene_to_file("res://game/td/battle/battle.tscn")


func _publish_menu_notice(key: String, severity: UserNotice.Severity) -> void:
	if events == null:
		return
	var notice := UserNotice.banner(key, [], severity)
	notice.replace_group = &"menu"
	notice.source = &"menu"
	events.publish(notice)
