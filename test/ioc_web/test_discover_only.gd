extends GutTest


func test_discover_only_registers_the_listed_controller() -> void:
	ProjectSettings.set_setting("web/test_fixtures", "true")
	var box := IOCContainer.new()
	box.setup(get_tree())
	box.discover_only([WebConfig, WebHook, WebPlayerService, WebPlayerApi], false)
	assert_null(box.app_scope.fetch(_definition(box, WebPlayerApi)))
	box.build_eager()
	var api := box.resolve(WebPlayerApi) as WebPlayerApi
	assert_not_null(api)
	var client := HttpTestClient.new(box.resolve(Dispatcher) as Dispatcher)
	client.get_request("/api/players/p1").expect_status(200).expect_json("id", "p1")
	box.shutdown()
	ProjectSettings.set_setting("web/test_fixtures", null)
	await get_tree().process_frame


func _definition(box: IOCContainer, type: GDScript) -> ComponentDefinition:
	for item in box.definitions:
		var definition := item as ComponentDefinition
		if definition != null and definition.type == type:
			return definition
	return null
