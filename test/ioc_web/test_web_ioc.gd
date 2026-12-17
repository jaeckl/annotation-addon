extends GutTest

var box: IOCContainer


func before_each() -> void:
	ProjectSettings.set_setting("web/test_fixtures", "true")
	ProjectSettings.set_setting("server/enabled", false)
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1:
			err.handled = true


func after_each() -> void:
	if box != null:
		box.shutdown()
	box = null
	ProjectSettings.set_setting("web/test_fixtures", null)
	ProjectSettings.set_setting("server/enabled", null)
	await get_tree().process_frame
	for child in get_tree().root.get_children():
		if child is WebServer:
			child.free()


func test_rest_controller_is_an_eager_product_without_component() -> void:
	var api := box.resolve(WebPlayerApi) as WebPlayerApi
	assert_not_null(api)
	assert_not_null(api.players)
	var client := HttpTestClient.new(box.resolve(Dispatcher) as Dispatcher)
	client.get_request("/api/players/p1").expect_status(200).expect_json("name", "Bea")
	client.post("/api/players").body({"name": "Cy"}).expect_status(201).expect_json("name", "Cy")


func test_lazy_rest_controller_is_rejected() -> void:
	box.shutdown()
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1:
			err.handled = true
	assert_push_error("Web: WebLazyApi is @Lazy")
	var found := false
	for item in box.definitions:
		var definition := item as ComponentDefinition
		if definition != null and definition.type == WebLazyApi:
			found = true
	assert_false(found, "a lazy REST controller is not registered")


func test_default_discover_does_not_start_a_server() -> void:
	for child in get_tree().root.get_children():
		assert_false(child is WebServer)
