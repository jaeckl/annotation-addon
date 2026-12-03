class_name TdWaveEntry
extends Resource

## One spawn group inside a wave.


@export var kind: StringName = &"runner"
@export var count: int = 1


func to_dict() -> Dictionary:
	return {"kind": String(kind), "count": count}
