extends GutTest


func test_engine_http_transport_unavailable_without_http_server() -> void:
	assert_false(EngineHttpTransport.engine_available())
	var transport := EngineHttpTransport.new()
	assert_eq(transport.listen("127.0.0.1", 0), ERR_UNAVAILABLE)
	assert_push_error("Web: EngineHttpTransport needs engine class HttpServer")
	assert_eq(transport.local_port(), 0)
	transport.close()


func test_tcp_transport_is_selected_when_http_server_missing() -> void:
	ProjectSettings.set_setting("server/enabled", false)
	var box := IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		err.handled = true
	var transport := box.resolve(HttpTransport)
	assert_true(transport is TcpHttpTransport)
	assert_false(transport is EngineHttpTransport)
	box.shutdown()
	await get_tree().process_frame
