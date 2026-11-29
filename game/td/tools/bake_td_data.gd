extends SceneTree

## One-shot: bake catalog.tres + waves.tres from the former hardcoded tables.
## Run: godot --headless --path . -s res://game/td/tools/bake_td_data.gd


func _init() -> void:
	var dir := "res://game/td/data"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var catalog := _catalog()
	var waves := _waves()
	var catalog_path := dir.path_join("catalog.tres")
	var waves_path := dir.path_join("waves.tres")
	var err := ResourceSaver.save(catalog, catalog_path)
	if err != OK:
		push_error("bake catalog failed: %s" % error_string(err))
		quit(1)
	err = ResourceSaver.save(waves, waves_path)
	if err != OK:
		push_error("bake waves failed: %s" % error_string(err))
		quit(1)
	print("baked %s and %s" % [catalog_path, waves_path])
	quit(0)


func _tower(id: StringName, label: String, color: Color, build_cost: int, upgrade_cost: Array[int], damage: Array[int], range_cells: Array[float], cooldown: float, aoe: float, slow: float) -> TdTowerSpec:
	var spec := TdTowerSpec.new()
	spec.id = id
	spec.label = label
	spec.color = color
	spec.build_cost = build_cost
	spec.upgrade_cost = upgrade_cost
	spec.damage = damage
	spec.range_cells = range_cells
	spec.cooldown = cooldown
	spec.aoe = aoe
	spec.slow = slow
	return spec


func _creep(id: StringName, hp: int, speed: float, bounty: int, radius: float, color: Color) -> TdCreepSpec:
	var spec := TdCreepSpec.new()
	spec.id = id
	spec.hp = hp
	spec.speed = speed
	spec.bounty = bounty
	spec.radius = radius
	spec.color = color
	return spec


func _entry(kind: StringName, count: int) -> TdWaveEntry:
	var entry := TdWaveEntry.new()
	entry.kind = kind
	entry.count = count
	return entry


func _wave(entries: Array[TdWaveEntry]) -> TdWaveSpec:
	var wave := TdWaveSpec.new()
	wave.entries = entries
	return wave


func _catalog() -> TdCatalogData:
	var data := TdCatalogData.new()
	data.towers = [
		_tower(&"arrow", "Arrow", Color(0.2, 0.75, 0.85), 40, [30, 50], [8, 12, 18], [2.2, 2.5, 2.9], 0.45, 0.0, 0.0),
		_tower(&"cannon", "Cannon", Color(0.95, 0.45, 0.2), 65, [45, 70], [14, 22, 34], [1.8, 2.0, 2.3], 0.9, 1.1, 0.0),
		_tower(&"slow", "Slow", Color(0.65, 0.35, 0.9), 50, [35, 55], [2, 3, 4], [2.0, 2.3, 2.6], 0.35, 0.0, 0.45),
	]
	data.creeps = [
		_creep(&"runner", 30, 55.0, 6, 10.0, Color(0.9, 0.3, 0.3)),
		_creep(&"tank", 120, 28.0, 18, 16.0, Color(0.35, 0.55, 0.35)),
		_creep(&"swarm", 14, 70.0, 3, 7.0, Color(0.95, 0.8, 0.2)),
		_creep(&"boss", 500, 22.0, 80, 22.0, Color(0.7, 0.1, 0.7)),
	]
	return data


func _waves() -> TdWaveTable:
	var table := TdWaveTable.new()
	table.waves = [
		_wave([_entry(&"runner", 6)]),
		_wave([_entry(&"runner", 8), _entry(&"swarm", 4)]),
		_wave([_entry(&"tank", 3), _entry(&"runner", 6)]),
		_wave([_entry(&"swarm", 12)]),
		_wave([_entry(&"tank", 4), _entry(&"swarm", 8)]),
		_wave([_entry(&"runner", 10), _entry(&"tank", 4)]),
		_wave([_entry(&"swarm", 16), _entry(&"runner", 8)]),
		_wave([_entry(&"tank", 6), _entry(&"runner", 10)]),
		_wave([_entry(&"boss", 1), _entry(&"runner", 8)]),
	]
	return table
