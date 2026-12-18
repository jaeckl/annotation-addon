extends GutTest


func test_localhost_only_property_publishes_the_filter() -> void:
	var box := IOCContainer.new()
	box.setup(get_tree())
	var source := MapPropertySource.new()
	source.fill({
		"server/enabled": false,
		"server/localhost_only": true,
	})
	box.environment.add_first(source)
	box.discover_only([WebConfig, WebHook, SerializeConfig], true)
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1:
			err.handled = true
	var filter := box.resolve(LocalhostOnlyFilter) as LocalhostOnlyFilter
	assert_not_null(filter)
	var dispatcher := box.resolve(Dispatcher) as Dispatcher
	assert_gt(dispatcher.filters.size(), 0)
	var found := false
	for item in dispatcher.filters:
		if item is LocalhostOnlyFilter:
			found = true
	assert_true(found)
	box.shutdown()
	await get_tree().process_frame
