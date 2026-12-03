@Controller
@SceneScoped
@Component
class_name TdOverlayController
extends RefCounted

## Pause / end overlay MVC. Structured end_kind + TdFormat for titles.

const END_NONE := 0
const END_WIN := 1
const END_LOST := 2

@Inject var view: TdOverlayView
@Inject var model: TdOverlayModel
@Inject var format: TdFormat
@Inject var runs: Runs
@Inject var slots: SaveSlots
@Inject var screens: ScreenHost

@Bind var pause_panel: Control
@Bind var end_panel: Control
@Bind var end_title: Label
@Bind var resume_button: Button
@Bind var save_button: Button
@Bind var pause_menu_button: Button
@Bind var end_menu_button: Button


@Ready
func arm() -> void:
	view.process_mode = Node.PROCESS_MODE_ALWAYS
	_sync()
	Bindings.link(Bindings.property(pause_panel, ^":visible"), model.pause_visible)
	Bindings.link(Bindings.property(end_panel, ^":visible"), model.end_visible)
	Bindings.link(Bindings.text(end_title), model.end_title)
	Bindings.on(resume_button.pressed).to(_resume)
	Bindings.on(save_button.pressed).to(_save)
	Bindings.on(pause_menu_button.pressed).to(_to_menu)
	Bindings.on(end_menu_button.pressed).to(_to_menu)
	screens.show(view)


@Process
func tick(_delta: float) -> void:
	_sync()


func _sync() -> void:
	var flow := _flow()
	if flow == null or format == null:
		model.pause_visible = false
		model.end_visible = false
		model.end_kind = END_NONE
		return
	model.pause_visible = flow.state == TdMatchFlow.Phase.PAUSED
	model.end_visible = flow.state == TdMatchFlow.Phase.WON or flow.state == TdMatchFlow.Phase.LOST
	if flow.state == TdMatchFlow.Phase.WON:
		model.end_kind = END_WIN
		model.end_title = format.end_win()
	elif flow.state == TdMatchFlow.Phase.LOST:
		model.end_kind = END_LOST
		model.end_title = format.end_lost()
	else:
		model.end_kind = END_NONE


func _resume() -> void:
	var flow := _flow()
	if flow != null and flow.state == TdMatchFlow.Phase.PAUSED:
		flow.try_goto(TdMatchFlow.Phase.PLAYING)


func _save() -> void:
	if slots != null:
		slots.write("td1")


func _to_menu() -> void:
	var flow := _flow()
	if flow != null and flow.state == TdMatchFlow.Phase.PAUSED:
		flow.try_goto(TdMatchFlow.Phase.PLAYING)
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if runs != null and runs.is_open():
		runs.end()
	tree.paused = false
	tree.change_scene_to_file("res://game/td/td_main.tscn")


func _flow() -> TdMatchFlow:
	return runs.resolve(TdMatchFlow) as TdMatchFlow if runs != null and runs.is_open() else null
