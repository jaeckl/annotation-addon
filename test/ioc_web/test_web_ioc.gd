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


func test_enabled_server_listens_and_serves_a_controller() -> void:
	box.shutdown()
	ProjectSettings.set_setting("server/enabled", true)
	ProjectSettings.set_setting("server/port", 0)
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web: WebLazyApi is @Lazy") == -1:
			err.handled = true
	assert_push_error("Web: WebLazyApi is @Lazy")
	var server: WebServer = null
	var waited := 0
	while waited < 30 and server == null:
		await get_tree().process_frame
		for child in get_tree().root.get_children():
			if child is WebServer:
				server = child
		waited += 1
	assert_not_null(server)
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1:
			err.handled = true
	var transport := box.resolve(HttpTransport) as TcpHttpTransport
	assert_not_null(transport)
	assert_gt(transport.local_port(), 0)
	var peer := StreamPeerTCP.new()
	assert_eq(peer.connect_to_host("127.0.0.1", transport.local_port()), OK)
	waited = 0
	while peer.get_status() == StreamPeerTCP.STATUS_CONNECTING and waited < 50:
		peer.poll()
		await get_tree().process_frame
		waited += 1
	assert_eq(peer.get_status(), StreamPeerTCP.STATUS_CONNECTED)
	peer.put_data("GET /api/players/p1 HTTP/1.1\r\nHost: localhost\r\n\r\n".to_utf8_buffer())
	var body := ""
	waited = 0
	while waited < 50 and body.find("Bea") == -1:
		peer.poll()
		var available := peer.get_available_bytes()
		if available > 0:
			var chunk: Array = peer.get_data(available)
			if int(chunk[0]) == OK:
				body += (chunk[1] as PackedByteArray).get_string_from_utf8()
		await get_tree().process_frame
		waited += 1
	peer.disconnect_from_host()
	assert_true(body.find("200") != -1, body)
	assert_true(body.find("Bea") != -1, body)
