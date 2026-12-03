class_name TdWaveTable
extends Resource

## Ordered campaign waves.


@export var waves: Array[TdWaveSpec] = []


func wave_count() -> int:
	return waves.size()


func plan_at(index: int) -> Array:
	if index < 0 or index >= waves.size():
		return []
	var wave := waves[index]
	if wave == null:
		return []
	return wave.to_plan()
