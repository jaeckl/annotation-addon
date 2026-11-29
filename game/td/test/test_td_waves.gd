extends GutTest


func test_wave_table_matches_legacy_plan_shape() -> void:
	var table := load("res://game/td/data/waves.tres") as TdWaveTable
	assert_not_null(table)
	assert_eq(table.wave_count(), 9)
	var last: Array = table.plan_at(8)
	assert_eq(last.size(), 2)
	assert_eq(String(last[0]["kind"]), "boss")
	assert_eq(int(last[0]["count"]), 1)
	assert_eq(String(last[1]["kind"]), "runner")


func test_wave_kinds_exist_in_catalog() -> void:
	var catalog := load("res://game/td/data/catalog.tres") as TdCatalogData
	var table := load("res://game/td/data/waves.tres") as TdWaveTable
	for i in table.wave_count():
		for entry in table.plan_at(i):
			var kind := StringName(str(entry.get("kind", "")))
			assert_not_null(catalog.creep(kind), "wave %s kind %s" % [i, kind])
