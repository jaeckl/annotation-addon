class_name TdWaveSpec
extends Resource

## Ordered spawn groups for one wave.


@export var entries: Array[TdWaveEntry] = []


func to_plan() -> Array:
	var plan: Array = []
	for entry in entries:
		if entry != null:
			plan.append(entry.to_dict())
	return plan


func total_count() -> int:
	var total := 0
	for entry in entries:
		if entry != null:
			total += entry.count
	return total
