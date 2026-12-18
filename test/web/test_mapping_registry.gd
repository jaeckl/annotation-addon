extends GutTest


func test_exact_path_wins_over_a_template() -> void:
	var registry := MappingRegistry.new()
	assert_true(registry.add(_row("GET", "/players/{id}", "by_id")))
	assert_true(registry.add(_row("GET", "/players/me", "me")))
	var exact := registry.match_path("GET", "/players/me")
	assert_eq(int(exact.get("status", 0)), 200)
	assert_eq(String((exact.get("row") as Dictionary).get("method", "")), "me")
	var templated := registry.match_path("GET", "/players/p1")
	assert_eq(String((templated.get("row") as Dictionary).get("method", "")), "by_id")
	assert_eq(String(((templated.get("row") as Dictionary).get("path_vars") as Dictionary).get("id", "")), "p1")


func test_a_known_path_with_the_wrong_verb_is_405() -> void:
	var registry := MappingRegistry.new()
	registry.add(_row("GET", "/players", "list"))
	var matched := registry.match_path("POST", "/players")
	assert_eq(int(matched.get("status", 0)), 405)
	assert_true((matched.get("allow") as PackedStringArray).has("GET"))


func test_an_unknown_path_is_404() -> void:
	var registry := MappingRegistry.new()
	registry.add(_row("GET", "/players", "list"))
	assert_eq(int(registry.match_path("GET", "/missing").get("status", 0)), 404)


func test_the_same_verb_and_pattern_is_rejected() -> void:
	var registry := MappingRegistry.new()
	assert_true(registry.add(_row("GET", "/players", "list")))
	assert_false(registry.add(_row("GET", "/players", "again")))
	assert_push_error("Web: GET /players is already mapped")


func _row(verb: String, pattern: String, method: String) -> Dictionary:
	return {
		"verb": verb,
		"pattern": pattern,
		"method": method,
		"label": "EchoApi",
		"controller": null,
		"params": [],
	}
