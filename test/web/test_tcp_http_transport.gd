extends GutTest

var _last_request: WebExchange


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
	transport.poll()
	assert_null(transport.take_exchange(), "a parsed request is not dispatched twice")


func test_query_plus_and_encoded_plus() -> void:
	var api := EchoApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(EchoApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var transport := TcpHttpTransport.new()
	assert_eq(transport.listen("127.0.0.1", 0), OK)
	var body := await _exchange(transport, dispatcher, "GET /echo/p1?q=a+b&plus=a%2Bb HTTP/1.1\r\nHost: localhost\r\n\r\n")
	assert_true(body.find("200") != -1, body)
	assert_not_null(_last_request)
	assert_eq(String(_last_request.request.query.get("q", "")), "a b")
	assert_eq(String(_last_request.request.query.get("plus", "")), "a+b")
	transport.close()


func test_chunked_body_is_501_and_large_body_is_413() -> void:
	var transport := TcpHttpTransport.new()
	transport.max_body_bytes = 8
	assert_eq(transport.listen("127.0.0.1", 0), OK)
	var chunked := await _raw(transport, "POST /echo HTTP/1.1\r\nHost: localhost\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n")
	assert_true(chunked.find("501") != -1, chunked)
	transport.close()
	assert_eq(transport.listen("127.0.0.1", 0), OK)
	transport.max_body_bytes = 8
	var large := await _raw(transport, "POST /echo HTTP/1.1\r\nHost: localhost\r\nContent-Length: 9\r\n\r\n123456789")
	assert_true(large.find("413") != -1, large)
	transport.close()


func _exchange(transport: TcpHttpTransport, dispatcher: Dispatcher, payload: String) -> String:
	var peer := await _connect(transport)
	peer.put_data(payload.to_utf8_buffer())
	var body := ""
	var waited := 0
	while waited < 50 and body.find("\r\n\r\n") == -1:
		peer.poll()
		transport.poll()
		var exchange := transport.take_exchange()
		if exchange != null:
			_last_request = exchange
			if not exchange.aborted:
				dispatcher.dispatch(exchange)
			transport.write(exchange)
		var available := peer.get_available_bytes()
		if available > 0:
			var chunk: Array = peer.get_data(available)
			if int(chunk[0]) == OK:
				body += (chunk[1] as PackedByteArray).get_string_from_utf8()
		await get_tree().process_frame
		waited += 1
	peer.disconnect_from_host()
	return body


func _raw(transport: TcpHttpTransport, payload: String) -> String:
	var peer := await _connect(transport)
	peer.put_data(payload.to_utf8_buffer())
	var body := ""
	var waited := 0
	while waited < 50 and body.find("\r\n\r\n") == -1:
		peer.poll()
		transport.poll()
		var exchange := transport.take_exchange()
		if exchange != null:
			transport.write(exchange)
		var available := peer.get_available_bytes()
		if available > 0:
			var chunk: Array = peer.get_data(available)
			if int(chunk[0]) == OK:
				body += (chunk[1] as PackedByteArray).get_string_from_utf8()
		await get_tree().process_frame
		waited += 1
	peer.disconnect_from_host()
	return body


func _connect(transport: TcpHttpTransport) -> StreamPeerTCP:
	var peer := StreamPeerTCP.new()
	assert_eq(peer.connect_to_host("127.0.0.1", transport.local_port()), OK)
	var waited := 0
	while peer.get_status() == StreamPeerTCP.STATUS_CONNECTING and waited < 50:
		peer.poll()
		transport.poll()
		await get_tree().process_frame
		waited += 1
	assert_eq(peer.get_status(), StreamPeerTCP.STATUS_CONNECTED)
	return peer
