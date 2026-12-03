extends GutTest


func test_tower_levels_and_upgrade_costs() -> void:
	var catalog := _catalog()
	var arrow := catalog.tower(&"arrow")
	assert_false(arrow.is_empty(), "arrow exists")
	assert_eq((arrow["damage"] as Array).size(), 3, "3 damage tiers")
	assert_eq((arrow["upgrade_cost"] as Array).size(), 2, "two upgrades to reach L3")
	assert_gt(int(arrow["build_cost"]), 0, "build costs gold")


func test_creep_bounties() -> void:
	var catalog := _catalog()
	assert_gt(int(catalog.creep(&"runner")["bounty"]), 0, "runner pays")
	assert_gt(int(catalog.creep(&"boss")["bounty"]), int(catalog.creep(&"swarm")["bounty"]), "boss pays more")


func test_content_settings_loads_tables() -> void:
	var content := _content()
	assert_not_null(content.catalog, "catalog resource")
	assert_not_null(content.waves, "waves resource")
	assert_eq(content.catalog.tower_kinds().size(), 3, "three towers")
	assert_eq(content.waves.wave_count(), 9, "nine waves")
	assert_eq(content.waves.plan_at(0)[0]["kind"], "runner")
	assert_eq(int(content.waves.plan_at(8)[0]["count"]), 1, "boss wave")


func _catalog() -> TdCatalog:
	var catalog := TdCatalog.new()
	catalog.content = _content()
	return catalog


func _content() -> TdContentSettings:
	var content := TdContentSettings.new()
	content.catalog = load("res://game/td/data/catalog.tres") as TdCatalogData
	content.waves = load("res://game/td/data/waves.tres") as TdWaveTable
	return content
