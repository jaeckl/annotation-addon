extends GutTest


func test_websocket_upgrade_calls_handler() -> void:
	var api := WsApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(WsApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var transport := TcpHttpTransport.new()
	assert_eq(transport.listen("127.0.0.1", 0), OK)
	var port := transport.local_port()
	var peer := StreamPeerTCP.new()
	assert_eq(peer.connect_to_host("127.0.0.1", port), OK)
	var waited := 0
	while peer.get_status() == StreamPeerTCP.STATUS_CONNECTING and waited < 50:
		peer.poll()
		transport.poll()
		await get_tree().process_frame
		waited += 1
	assert_eq(peer.get_status(), StreamPeerTCP.STATUS_CONNECTED)
	var key := Marshalls.raw_to_base64("0123456789abcdef".to_utf8_buffer())
	var payload := "GET /ws/echo HTTP/1.1\r\nHost: localhost\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: %s\r\nSec-WebSocket-Version: 13\r\n\r\n" % key
	peer.put_data(payload.to_utf8_buffer())
	var raw := PackedByteArray()
	waited = 0
	while waited < 50:
		peer.poll()
		transport.poll()
		var exchange := transport.take_exchange()
		if exchange != null:
			transport.write(exchange)
			dispatcher.dispatch(exchange)
		var available := peer.get_available_bytes()
		if available > 0:
			var chunk: Array = peer.get_data(available)
			if int(chunk[0]) == OK:
				raw.append_array(chunk[1])
		var text := raw.get_string_from_utf8()
		if text.find("101") != -1 and text.find("\r\n\r\n") != -1:
			break
		await get_tree().process_frame
		waited += 1
	var body := raw.get_string_from_utf8()
	assert_true(body.find("101") != -1, body)
	assert_true(body.find("Sec-WebSocket-Accept") != -1, body)
	assert_not_null(api.last_session)
	var header_end := -1
	for index in range(raw.size() - 3):
		if raw[index] == 13 and raw[index + 1] == 10 and raw[index + 2] == 13 and raw[index + 3] == 10:
			header_end = index
			break
	assert_ne(header_end, -1)
	var leftover := raw.slice(header_end + 4)
	waited = 0
	while waited < 50 and leftover.size() < 2:
		peer.poll()
		var available := peer.get_available_bytes()
		if available > 0:
			var chunk: Array = peer.get_data(available)
			if int(chunk[0]) == OK:
				leftover.append_array(chunk[1])
		await get_tree().process_frame
		waited += 1
	var decoded := WebSocketFraming.try_decode(leftover)
	assert_false(decoded.is_empty(), "expected server hello frame in %s bytes" % leftover.size())
	assert_eq((decoded.get("payload", PackedByteArray()) as PackedByteArray).get_string_from_utf8(), "hello")
	# Client-masked text frame for "ping"
	var mask := PackedByteArray([1, 2, 3, 4])
	var ping_bytes := "ping".to_utf8_buffer()
	var frame := PackedByteArray([0x81, 0x84])
	frame.append_array(mask)
	for index in ping_bytes.size():
		frame.append(ping_bytes[index] ^ mask[index % 4])
	peer.put_data(frame)
	waited = 0
	var got := ""
	while waited < 50 and got.is_empty():
		peer.poll()
		api.last_session.poll()
		got = api.last_session.take_text()
		await get_tree().process_frame
		waited += 1
	assert_eq(got, "ping")
	transport.close()
	peer.disconnect_from_host()


func test_websocket_accept_key() -> void:
	# RFC 6455 example key
	var accept := WebSocketFraming.accept_key("dGhlIHNhbXBsZSBub25jZQ==")
	assert_eq(accept, "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=")
