class_name TdCatalogData
extends Resource

## Tower + creep tables. Catalog indexes by id.


@export var towers: Array[TdTowerSpec] = []
@export var creeps: Array[TdCreepSpec] = []


func tower(kind: StringName) -> TdTowerSpec:
	for spec in towers:
		if spec != null and spec.id == kind:
			return spec
	return null


func creep(kind: StringName) -> TdCreepSpec:
	for spec in creeps:
		if spec != null and spec.id == kind:
			return spec
	return null


func tower_kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	for spec in towers:
		if spec != null and spec.id != &"":
			out.append(spec.id)
	return out
