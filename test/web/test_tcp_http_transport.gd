extends GutTest


func test_localhost_get_returns_json() -> void:
	var api := EchoApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(EchoApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var transport := TcpHttpTransport.new()
	assert_eq(transport.listen("127.0.0.1", 0), OK)
	var port := transport.local_port()
	assert_gt(port, 0)
	var peer := StreamPeerTCP.new()
	assert_eq(peer.connect_to_host("127.0.0.1", port), OK)
	var waited := 0
	while peer.get_status() == StreamPeerTCP.STATUS_CONNECTING and waited < 50:
		peer.poll()
		transport.poll()
		await get_tree().process_frame
		waited += 1
	assert_eq(peer.get_status(), StreamPeerTCP.STATUS_CONNECTED)
	var payload := "GET /echo/p9 HTTP/1.1\r\nHost: localhost\r\n\r\n"
	peer.put_data(payload.to_utf8_buffer())
	var body := ""
	waited = 0
	while waited < 50 and body.find("p9") == -1:
		peer.poll()
		transport.poll()
		var exchange := transport.take_exchange()
		if exchange != null:
			dispatcher.dispatch(exchange)
			transport.write(exchange)
		var available := peer.get_available_bytes()
		if available > 0:
			var chunk: Array = peer.get_data(available)
			if int(chunk[0]) == OK:
				body += (chunk[1] as PackedByteArray).get_string_from_utf8()
		await get_tree().process_frame
		waited += 1
	transport.close()
	peer.disconnect_from_host()
	assert_true(body.find("200") != -1, body)
	assert_true(body.find("p9") != -1, body)
