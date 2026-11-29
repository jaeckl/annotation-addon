class_name TdCreepSpec
extends Resource

## One creep kind.


@export var id: StringName = &""
@export var hp: int = 1
@export var speed: float = 40.0
@export var bounty: int = 1
@export var radius: float = 10.0
@export var color: Color = Color.WHITE


func to_dict() -> Dictionary:
	return {
		"hp": hp,
		"speed": speed,
		"bounty": bounty,
		"radius": radius,
		"color": color,
	}
