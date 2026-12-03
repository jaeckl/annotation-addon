extends GutTest

## PropertyWeaver derives @Formatted getters and notifies dependents.

var box: IOCContainer


func before_each() -> void:
	PropNotify.clear()
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()


func after_each() -> void:
	if box != null:
		box.shutdown()
	box = null
	PropNotify.clear()


func test_formatted_get_follows_sources_and_forbids_set() -> void:
	var host := box.resolve(MvcFormatted) as MvcFormatted
	assert_not_null(host)
	assert_eq(host.gold_text, "Gold: 0")
	assert_eq(host.wave_text, "Wave: 1 / 1")
	var seen: Array = []
	PropNotify.listen(host, &"gold_text", func(next: Variant) -> void:
		seen.append(next)
	)
	PropNotify.listen(host, &"wave_text", func(next: Variant) -> void:
		seen.append(next)
	)
	host.gold = 12
	assert_eq(host.gold_text, "Gold: 12")
	assert_eq(seen, ["Gold: 12"])
	host.wave_index = 2
	assert_eq(host.wave_text, "Wave: 2 / 1")
	assert_eq(seen, ["Gold: 12", "Wave: 2 / 1"])
	host.wave_count = 9
	assert_eq(host.wave_text, "Wave: 2 / 9")
	assert_eq(seen[seen.size() - 1], "Wave: 2 / 9")
	host.gold_text = "nope"
	assert_engine_error("MvcFormatted.gold_text is @Formatted and cannot be set.")
	assert_eq(host.gold_text, "Gold: 12")
