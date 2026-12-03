class_name TdTowerSpec
extends Resource

## One tower kind. Levels 1..n; upgrade_cost[i] pays to reach level i+2.


@export var id: StringName = &""
@export var label: String = ""
@export var color: Color = Color.WHITE
@export var build_cost: int = 0
@export var upgrade_cost: Array[int] = []
@export var damage: Array[int] = []
@export var range_cells: Array[float] = []
@export var cooldown: float = 1.0
@export var aoe: float = 0.0
@export var slow: float = 0.0


func to_dict() -> Dictionary:
	return {
		"label": label,
		"color": color,
		"build_cost": build_cost,
		"upgrade_cost": upgrade_cost.duplicate(),
		"damage": damage.duplicate(),
		"range": range_cells.duplicate(),
		"cooldown": cooldown,
		"aoe": aoe,
		"slow": slow,
	}
