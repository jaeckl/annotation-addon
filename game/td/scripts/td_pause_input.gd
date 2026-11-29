@ProcessMode(Node.PROCESS_MODE_ALWAYS)
@SceneScoped
@Component
class_name TdPauseInput
extends Node

## Esc pause/resume while the tree is paused. Play clicks stay on
## TdBattleInput so they do not fire under pause.

@Inject var runs: Runs


func _unhandled_input(event: InputEvent) -> void:
	var flow := runs.resolve(TdMatchFlow) as TdMatchFlow if runs != null and runs.is_open() else null
	if flow == null:
		return
	if event.is_action_pressed("ui_cancel"):
		if flow.state == TdMatchFlow.Phase.PLAYING or flow.state == TdMatchFlow.Phase.PAUSED:
			flow.toggle_pause()
		get_viewport().set_input_as_handled()
