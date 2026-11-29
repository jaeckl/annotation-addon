@Controller
@SceneScoped
@Component
class_name TdOverlayController
extends RefCounted

## Pause / end overlay MVC. Replaces hand-wired TdBattleOverlay node digs.

@Inject var view: TdOverlayView
@Inject var model: TdOverlayModel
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
	if flow == null:
		model.pause_visible = false
		model.end_visible = false
		return
	model.pause_visible = flow.state == TdMatchFlow.Phase.PAUSED
	model.end_visible = flow.state == TdMatchFlow.Phase.WON or flow.state == TdMatchFlow.Phase.LOST
	if flow.state == TdMatchFlow.Phase.WON:
		model.end_title = "You win"
	elif flow.state == TdMatchFlow.Phase.LOST:
		model.end_title = "Defeat"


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
