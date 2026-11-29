@SceneScoped
@Eager
@Component
class_name TdBattleLoop
extends RefCounted

## Combat-step module for one battle scene. Keeps wave/tower simulation out of
## the painted TdBattle shell.

@Inject var runs: Runs


func advance(delta: float) -> void:
	var flow := _flow()
	var playing: bool = flow == null or flow.state == TdMatchFlow.Phase.PLAYING
	if not playing:
		return
	var waves := _waves()
	var towers := _towers()
	if waves != null:
		waves.advance_creeps(delta)
	if towers != null and waves != null:
		towers.tick(delta, waves.creeps)


func _flow() -> TdMatchFlow:
	return runs.resolve(TdMatchFlow) as TdMatchFlow if runs != null and runs.is_open() else null


func _waves() -> TdWaveDirector:
	return runs.resolve(TdWaveDirector) as TdWaveDirector if runs != null and runs.is_open() else null


func _towers() -> TdTowerField:
	return runs.resolve(TdTowerField) as TdTowerField if runs != null and runs.is_open() else null
