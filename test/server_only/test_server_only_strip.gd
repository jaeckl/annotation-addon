extends GutTest

## Pure source rewriter used by the client export plugin.


func test_should_strip_only_for_client_feature() -> void:
	assert_false(ServerOnlyStrip.should_strip(PackedStringArray()), "default keeps bodies")
	assert_false(ServerOnlyStrip.should_strip(PackedStringArray(["dedicated_server"])), "server keeps")
	assert_false(ServerOnlyStrip.should_strip(PackedStringArray(["client", "dedicated_server"])), "dedicated wins")
	assert_true(ServerOnlyStrip.should_strip(PackedStringArray(["client"])), "client strips")
	assert_true(ServerOnlyStrip.should_strip(PackedStringArray(["windows", "client"])), "client among features")


func test_strip_leaves_unmarked_methods_alone() -> void:
	var source := "\n".join([
		"extends Node",
		"",
		"func keep() -> void:",
		"\thits += 1",
		"",
	])
	assert_eq(ServerOnlyStrip.strip_source(source), source)


func test_strip_stubs_void_and_typed_returns() -> void:
	var source := "\n".join([
		"extends Node",
		"",
		"@ServerOnly",
		"func apply_hit(amount: int) -> void:",
		"\thits += amount",
		"\t_secret(amount)",
		"",
		"@ServerOnly",
		"func score() -> int:",
		"\treturn hits * 2",
		"",
		"@ServerOnly",
		"func flag() -> bool:",
		"\treturn hits > 0",
		"",
		"@ServerOnly",
		"func name_of() -> String:",
		"\treturn last_label",
		"",
		"@ServerOnly",
		"func where() -> Vector2:",
		"\treturn position",
		"",
		"func plain() -> void:",
		"\thits += 10",
		"",
	])
	var stripped := ServerOnlyStrip.strip_source(source)
	assert_true(stripped.find("hits += amount") < 0, "void body gone")
	assert_true(stripped.find("_secret(amount)") < 0, "helper call gone")
	assert_true(stripped.find("return hits * 2") < 0, "int body gone")
	assert_true(stripped.find("return hits > 0") < 0, "bool body gone")
	assert_true(stripped.find("return last_label") < 0, "string body gone")
	assert_true(stripped.find("return position") < 0, "vector body gone")
	assert_true(stripped.find("hits += 10") >= 0, "plain body kept")
	assert_true(stripped.find("func apply_hit(amount: int) -> void:") >= 0, "signature kept")
	assert_true(stripped.find("func score() -> int:") >= 0)
	var apply_idx := stripped.find("func apply_hit")
	var score_idx := stripped.find("func score()")
	var plain_idx := stripped.find("func plain()")
	assert_true(stripped.find("\tpass", apply_idx) >= 0 and stripped.find("\tpass", apply_idx) < score_idx, "void → pass")
	assert_true(stripped.find("\treturn 0", score_idx) >= 0 and stripped.find("\treturn 0", score_idx) < plain_idx, "int → 0")
	assert_true(stripped.find("\treturn false") >= 0, "bool → false")
	assert_true(stripped.find("\treturn \"\"") >= 0, "String → empty")
	assert_true(stripped.find("\treturn Vector2.ZERO") >= 0, "Vector2 → ZERO")


func test_strip_keeps_sibling_annotations_and_rpc() -> void:
	var source := "\n".join([
		"extends Node",
		"",
		"@ServerOnly",
		"@rpc(\"authority\", \"call_local\")",
		"func sync_hit(amount: int) -> void:",
		"\thits += amount",
		"",
	])
	var stripped := ServerOnlyStrip.strip_source(source)
	assert_true(stripped.find("@ServerOnly") >= 0)
	assert_true(stripped.find("@rpc(\"authority\", \"call_local\")") >= 0, "rpc mark kept for registration")
	assert_true(stripped.find("func sync_hit(amount: int) -> void:") >= 0)
	assert_true(stripped.find("hits += amount") < 0)
	assert_true(stripped.find("\tpass") >= 0)


func test_strip_handles_untyped_and_variant_returns() -> void:
	var source := "\n".join([
		"extends Node",
		"",
		"@ServerOnly",
		"func raw():",
		"\treturn hits",
		"",
		"@ServerOnly",
		"func any() -> Variant:",
		"\treturn self",
		"",
		"@ServerOnly",
		"func bag() -> Array[int]:",
		"\treturn [hits]",
		"",
	])
	var stripped := ServerOnlyStrip.strip_source(source)
	assert_true(stripped.find("\tpass") >= 0, "untyped → pass")
	assert_true(stripped.find("\treturn null") >= 0, "Variant / object → null")
	assert_true(stripped.find("\treturn []") >= 0, "typed Array → []")
	assert_true(stripped.find("return hits") < 0)
	assert_true(stripped.find("return self") < 0)
	assert_true(stripped.find("return [hits]") < 0)


func test_strip_bytes_match_utf8_source() -> void:
	var source := "@ServerOnly\nfunc x() -> void:\n\tok = true\n"
	var bytes := ServerOnlyStrip.strip_bytes(source)
	assert_eq(bytes.get_string_from_utf8(), ServerOnlyStrip.strip_source(source))
