@SceneScoped
@Eager
@Component
class_name TdBattleOverlay
extends RefCounted

## Overlay/pause/navigation module for one battle scene. TdBattle stays a thin
## shell while this module owns pause/end panel behavior.

@Inject var slots: SaveSlots
@Inject var runs: Runs

var _pause_panel: Control
var _end_panel: Control
var _end_title: Label
var _bound := false


func attach(root: TdBattle) -> void:
	_pause_panel = root.get_node(^"CanvasLayer/Pause") as Control
	_end_panel = root.get_node(^"CanvasLayer/End") as Control
	_end_title = root.get_node(^"CanvasLayer/End/Title") as Label
	if _pause_panel != null:
		_pause_panel.visible = false
	if _end_panel != null:
		_end_panel.visible = false
	if _bound:
		return
	_bound = true
	(root.get_node(^"CanvasLayer/Pause/Resume") as Button).pressed.connect(_resume)
	(root.get_node(^"CanvasLayer/Pause/Save") as Button).pressed.connect(_save)
	(root.get_node(^"CanvasLayer/Pause/Menu") as Button).pressed.connect(_to_menu.bind(root))
	(root.get_node(^"CanvasLayer/End/Menu") as Button).pressed.connect(_to_menu.bind(root))


func refresh() -> void:
	var flow := _flow()
	if flow == null:
		return
	if _pause_panel != null:
		_pause_panel.visible = flow.state == TdMatchFlow.Phase.PAUSED
	if _end_panel != null:
		_end_panel.visible = flow.state == TdMatchFlow.Phase.WON or flow.state == TdMatchFlow.Phase.LOST
	if _end_title == null:
		return
	if flow.state == TdMatchFlow.Phase.WON:
		_end_title.text = "You win"
	elif flow.state == TdMatchFlow.Phase.LOST:
		_end_title.text = "Defeat"


func _resume() -> void:
	var flow := _flow()
	if flow != null and flow.state == TdMatchFlow.Phase.PAUSED:
		flow.try_goto(TdMatchFlow.Phase.PLAYING)


func _save() -> void:
	if slots != null:
		slots.write("td1")


func _to_menu(root: TdBattle) -> void:
	var flow := _flow()
	if flow != null and flow.state == TdMatchFlow.Phase.PAUSED:
		flow.try_goto(TdMatchFlow.Phase.PLAYING)
	var tree := root.get_tree()
	if runs != null and runs.is_open():
		runs.end()
	tree.paused = false
	tree.change_scene_to_file("res://game/td/td_main.tscn")


func _flow() -> TdMatchFlow:
	return runs.resolve(TdMatchFlow) as TdMatchFlow if runs != null and runs.is_open() else null
