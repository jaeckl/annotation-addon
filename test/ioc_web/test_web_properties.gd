extends GutTest


func test_web_properties_bind_from_the_property_environment() -> void:
	var box := IOCContainer.new()
	box.setup(get_tree())
	var source := MapPropertySource.new()
	source.fill({
		"server/port": 9090,
		"server/cors_enabled": true,
		"server/keep_alive": true,
		"server/enabled": false,
	})
	box.environment.add_first(source)
	box.discover_only([WebConfig, WebHook, SerializeConfig], true)
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1:
			err.handled = true
	var properties := box.resolve(WebProperties) as WebProperties
	assert_not_null(properties)
	assert_eq(properties.port, 9090)
	assert_true(properties.cors_enabled)
	assert_true(properties.keep_alive)
	assert_false(properties.enabled)
	var dispatcher := box.resolve(Dispatcher) as Dispatcher
	assert_true(dispatcher.cors_enabled)
	assert_true(dispatcher.codec.supports_objects())
	box.shutdown()
	await get_tree().process_frame
