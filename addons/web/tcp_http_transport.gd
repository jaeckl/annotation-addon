class_name TcpHttpTransport
extends HttpTransport

## HTTP/1.1 listener on TCPServer. keep_alive false closes after one response.
## Optional TLS via StreamPeerTLS when ssl_enabled (default false).
## WebSocket upgrades complete HTTP 101 here and leave the stream open.
var max_body_bytes: int = 1048576
var max_header_bytes: int = 16384
var idle_timeout_ms: int = 10000
var keep_alive: bool = false
var ssl_enabled: bool = false
var ssl_key_path: String = ""
var ssl_cert_path: String = ""
var ssl_options: TLSOptions = null

var _server := TCPServer.new()
var _clients: Array = []
var _ready: Array = []
var _listening := false
var _bind_address: String = "127.0.0.1"


func listen(bind: String, port: int) -> Error:
	close()
	var address := bind.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	_bind_address = address
	if ssl_enabled:
		var prepared := _prepare_tls()
		if prepared != OK:
			return prepared
	var err := _server.listen(port, address)
	_listening = err == OK
	return err


func poll() -> void:
	if not _listening:
		return
	while _server.is_connection_available():
		var peer := _server.take_connection()
		if peer == null:
			break
		peer.set_no_delay(true)
		var client := {
			"tcp": peer,
			"stream": peer as StreamPeer,
			"buffer": PackedByteArray(),
			"seen": Time.get_ticks_msec(),
			"tls_pending": false,
		}
		if ssl_enabled and ssl_options != null:
			var tls := StreamPeerTLS.new()
			var accept_err := tls.accept_stream(peer, ssl_options)
			if accept_err != OK:
				peer.disconnect_from_host()
				continue
			client["stream"] = tls
			client["tls"] = tls
			client["tls_pending"] = true
		_clients.append(client)
	var kept: Array = []
	for item in _clients:
		var client: Dictionary = item
		if bool(client.get("websocket", false)):
			kept.append(client)
			continue
		if not _poll_stream(client):
			continue
		if bool(client.get("parsed", false)):
			kept.append(client)
			continue
		if Time.get_ticks_msec() - int(client.get("seen", 0)) > idle_timeout_ms:
			_disconnect(client)
			continue
		var exchange := _try_parse(client)
		if exchange != null:
			client["parsed"] = true
			client["exchange"] = exchange
			_ready.append(exchange)
		kept.append(client)
	_clients = kept


func take_exchange() -> WebExchange:
	if _ready.is_empty():
		return null
	return _ready.pop_front()


func write(exchange: WebExchange) -> void:
	if exchange == null:
		return
	var client := _client_for(exchange)
	if client.is_empty():
		return
	var stream: StreamPeer = client.get("stream")
	if stream == null:
		return
	if exchange.attribute("websocket_upgrade") == true:
		_write_websocket(exchange, client, stream)
		return
	var response := exchange.response
	if response == null:
		response = WebResponse.new()
		response.status = 500
	var lines := "HTTP/1.1 %d %s\r\n" % [response.status, JsonSupport.reason(response.status)]
	var headers := response.headers.duplicate()
	if not headers.has("content-type") and response.body.size() > 0:
		headers["content-type"] = "application/json"
	headers["content-length"] = str(response.body.size())
	var request_connection := ""
	if exchange.request != null:
		request_connection = exchange.request.header("connection").to_lower()
	var close_after := not keep_alive or request_connection == "close"
	headers["connection"] = "close" if close_after else "keep-alive"
	for key in headers:
		lines += "%s: %s\r\n" % [key, headers[key]]
	lines += "\r\n"
	var bytes := lines.to_utf8_buffer()
	bytes.append_array(response.body)
	stream.put_data(bytes)
	if close_after:
		_disconnect(client)
		_drop(exchange)
	else:
		_reset_client(exchange)


func close() -> void:
	for item in _clients:
		_disconnect(item as Dictionary)
	_clients.clear()
	_ready.clear()
	if _listening:
		_server.stop()
	_listening = false
	ssl_options = null


func local_port() -> int:
	if not _listening:
		return 0
	return _server.get_local_port()


func _prepare_tls() -> Error:
	if ssl_options != null:
		return OK
	if not ssl_key_path.is_empty() and not ssl_cert_path.is_empty():
		var key := CryptoKey.new()
		var cert := X509Certificate.new()
		if key.load(ssl_key_path) != OK:
			push_error("Web: could not load TLS key %s." % ssl_key_path)
			return ERR_CANT_OPEN
		if cert.load(ssl_cert_path) != OK:
			push_error("Web: could not load TLS certificate %s." % ssl_cert_path)
			return ERR_CANT_OPEN
		ssl_options = TLSOptions.server(key, cert)
		return OK
	if not _is_loopback(_bind_address):
		push_error("Web: server/ssl needs key and certificate paths when binding %s." % _bind_address)
		return ERR_INVALID_PARAMETER
	var crypto := Crypto.new()
	var key := crypto.generate_rsa(2048)
	var cert := crypto.generate_self_signed_certificate(key, "CN=localhost")
	ssl_options = TLSOptions.server(key, cert)
	return OK


func _is_loopback(address: String) -> bool:
	var value := address.strip_edges().to_lower()
	return value == "127.0.0.1" or value == "::1" or value == "localhost"


func _poll_stream(client: Dictionary) -> bool:
	var tcp: StreamPeerTCP = client.get("tcp")
	if tcp != null:
		tcp.poll()
		if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			return false
	var tls: StreamPeerTLS = client.get("tls")
	if tls != null:
		tls.poll()
		var status := tls.get_status()
		if status == StreamPeerTLS.STATUS_HANDSHAKING:
			return true
		if status != StreamPeerTLS.STATUS_CONNECTED:
			return false
		client["tls_pending"] = false
	if bool(client.get("tls_pending", false)):
		return true
	var stream: StreamPeer = client.get("stream")
	if stream == null:
		return false
	var available := stream.get_available_bytes()
	if available > 0:
		var chunk: Array = stream.get_data(available)
		if int(chunk[0]) == OK:
			var buffer: PackedByteArray = client.get("buffer")
			buffer.append_array(chunk[1])
			client["buffer"] = buffer
			client["seen"] = Time.get_ticks_msec()
	return true


func _try_parse(client: Dictionary) -> WebExchange:
	if bool(client.get("tls_pending", false)):
		return null
	var buffer: PackedByteArray = client.get("buffer")
	var split := _header_end(buffer)
	if split == -1:
		if buffer.size() > max_header_bytes:
			return _reject(client, 431, "Headers too large.")
		return null
	if split > max_header_bytes:
		return _reject(client, 431, "Headers too large.")
	var head := buffer.slice(0, split).get_string_from_utf8()
	var lines := head.split("\r\n")
	if lines.is_empty():
		return _reject(client, 400, "Bad request line.")
	var parts := String(lines[0]).split(" ")
	if parts.size() < 3:
		return _reject(client, 400, "Bad request line.")
	var headers := {}
	for index in range(1, lines.size()):
		var line := String(lines[index])
		var colon := line.find(":")
		if colon <= 0:
			continue
		headers[line.substr(0, colon).strip_edges().to_lower()] = line.substr(colon + 1).strip_edges()
	if String(headers.get("transfer-encoding", "")).to_lower().find("chunked") != -1:
		return _reject(client, 501, "Chunked bodies are not supported.")
	var length := 0
	if headers.has("content-length"):
		var raw_length := String(headers["content-length"])
		if not raw_length.is_valid_int():
			return _reject(client, 400, "Bad Content-Length.")
		length = raw_length.to_int()
	if length < 0:
		return _reject(client, 400, "Bad Content-Length.")
	if length > max_body_bytes:
		return _reject(client, 413, "Body too large.")
	var header_bytes := split + 4
	if buffer.size() < header_bytes + length:
		return null
	var exchange := WebExchange.new()
	var request := exchange.request
	request.method = String(parts[0]).to_upper()
	var target := String(parts[1])
	var query_at := target.find("?")
	if query_at == -1:
		request.path = target
	else:
		request.path = target.substr(0, query_at)
		request.query = _parse_query(target.substr(query_at + 1))
	request.headers = headers
	request.content_type = String(headers.get("content-type", ""))
	request.body = buffer.slice(header_bytes, header_bytes + length)
	var tcp: StreamPeerTCP = client.get("tcp")
	if tcp != null:
		request.remote_address = tcp.get_connected_host()
	if _is_websocket_upgrade(headers):
		exchange.set_attribute("websocket_upgrade", true)
		exchange.set_attribute("sec_websocket_key", String(headers.get("sec-websocket-key", "")))
		var stream: StreamPeer = client.get("stream")
		var session := WebSocketSession.new(stream)
		session.path = request.path
		session.query = request.query
		session.headers = headers
		session.remote_address = request.remote_address
		exchange.set_attribute("websocket_session", session)
		client["session"] = session
	client["parsed"] = true
	return exchange


func _is_websocket_upgrade(headers: Dictionary) -> bool:
	var upgrade := String(headers.get("upgrade", "")).to_lower()
	var connection := String(headers.get("connection", "")).to_lower()
	return upgrade == "websocket" and connection.find("upgrade") != -1


func _write_websocket(exchange: WebExchange, client: Dictionary, stream: StreamPeer) -> void:
	var key := String(exchange.attribute("sec_websocket_key"))
	if key.is_empty():
		exchange.response.status = 400
		exchange.response.text("Missing Sec-WebSocket-Key.")
		stream.put_data(("HTTP/1.1 400 Bad Request\r\nContent-Length: %d\r\n\r\n%s" % [
			exchange.response.body.size(),
			exchange.response.body_text(),
		]).to_utf8_buffer())
		_disconnect(client)
		_drop(exchange)
		return
	stream.put_data(WebSocketFraming.upgrade_response(key))
	client["websocket"] = true
	exchange.response.status = 101
	exchange.response.headers["upgrade"] = "websocket"
	exchange.response.headers["connection"] = "Upgrade"
	var session: Variant = exchange.attribute("websocket_session")
	if session is WebSocketSession:
		(session as WebSocketSession).mark_open()


func _reject(client: Dictionary, status: int, message: String) -> WebExchange:
	var exchange := WebExchange.new()
	exchange.request.method = "GET"
	exchange.request.path = "/"
	exchange.response.json(JsonSupport.error_body(status, JsonSupport.reason(status), message, "/"), status)
	exchange.aborted = true
	return exchange


func _parse_query(raw: String) -> Dictionary:
	var query := {}
	if raw.is_empty():
		return query
	for pair in raw.split("&", false):
		var text := String(pair)
		var eq := text.find("=")
		var key := text if eq == -1 else text.substr(0, eq)
		var value := "" if eq == -1 else text.substr(eq + 1)
		key = _decode_form(key)
		value = _decode_form(value)
		if query.has(key):
			var existing: Variant = query[key]
			if existing is Array:
				(existing as Array).append(value)
			else:
				query[key] = [existing, value]
		else:
			query[key] = value
	return query


func _header_end(buffer: PackedByteArray) -> int:
	if buffer.size() < 4:
		return -1
	for index in range(buffer.size() - 3):
		if buffer[index] == 13 and buffer[index + 1] == 10 and buffer[index + 2] == 13 and buffer[index + 3] == 10:
			return index
	return -1


func _decode_form(text: String) -> String:
	return text.replace("+", " ").uri_decode()


func _client_for(exchange: WebExchange) -> Dictionary:
	for item in _clients:
		var client: Dictionary = item
		if client.get("exchange") == exchange:
			return client
	return {}


func _peer_for(exchange: WebExchange) -> StreamPeerTCP:
	var client := _client_for(exchange)
	return client.get("tcp")


func _disconnect(client: Dictionary) -> void:
	var tcp: StreamPeerTCP = client.get("tcp")
	if tcp != null:
		tcp.disconnect_from_host()


func _drop(exchange: WebExchange) -> void:
	var kept: Array = []
	for item in _clients:
		var client: Dictionary = item
		if client.get("exchange") == exchange:
			continue
		kept.append(client)
	_clients = kept


func _reset_client(exchange: WebExchange) -> void:
	for item in _clients:
		var client: Dictionary = item
		if client.get("exchange") != exchange:
			continue
		client["buffer"] = PackedByteArray()
		client["parsed"] = false
		client.erase("exchange")
		client["seen"] = Time.get_ticks_msec()
		return
