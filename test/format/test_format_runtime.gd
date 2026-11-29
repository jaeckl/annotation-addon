extends GutTest

## FormatRuntime: key / template / fallbacks + MemberRef args from a host.


class Host:
	extends RefCounted
	var gold: int = 12
	var wave_index: int = 2
	var wave_count: int = 9


func test_format_uses_translation_fallback_and_percent() -> void:
	var fallbacks := {"demo.gold": "Gold: %d", "demo.plain": "Ready"}
	assert_eq(FormatRuntime.format("demo.gold", [12], fallbacks), "Gold: 12")
	assert_eq(FormatRuntime.format("demo.plain", [], fallbacks), "Ready")
	assert_eq(FormatRuntime.format("demo.missing", [1], fallbacks), "demo.missing")


func test_format_prefers_mark_template_over_fallback_map() -> void:
	assert_eq(
		FormatRuntime.format("demo.gold", [3], {"demo.gold": "Gold: %d"}, "Coins %d"),
		"Coins 3"
	)


func test_apply_reads_member_refs_from_host() -> void:
	var host := Host.new()
	var gold_mark := _mark({
		"from": MemberRef.create(&"Host", &"gold", MemberRef.KIND_PROPERTY),
		"key": "demo.gold",
		"template": "Gold: %d",
	})
	assert_eq(FormatRuntime.apply(host, gold_mark), "Gold: 12")
	var wave_mark := _mark({
		"from": [
			MemberRef.create(&"Host", &"wave_index", MemberRef.KIND_PROPERTY),
			MemberRef.create(&"Host", &"wave_count", MemberRef.KIND_PROPERTY),
		],
		"key": "demo.wave",
		"template": "Wave: %d / %d",
	})
	assert_eq(FormatRuntime.apply(host, wave_mark), "Wave: 2 / 9")


func _mark(values: Dictionary) -> Formatted:
	return AnnotationUtils.instantiate_annotation({
		"name": "Formatted",
		"values": values,
	}) as Formatted
