class_name TcpHttpTransport
extends HttpTransport

## HTTP/1.1 listener on TCPServer. keep_alive false closes after one response.
var max_body_bytes: int = 1048576
var max_header_bytes: int = 16384
var idle_timeout_ms: int = 10000
var keep_alive: bool = false

var _server := TCPServer.new()
var _clients: Array = []
var _ready: Array = []
var _listening := false


func listen(bind: String, port: int) -> Error:
	close()
	var address := bind.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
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
		_clients.append({
			"peer": peer,
			"buffer": PackedByteArray(),
			"seen": Time.get_ticks_msec(),
		})
	var kept: Array = []
	for item in _clients:
		var client: Dictionary = item
		var peer: StreamPeerTCP = client.get("peer")
		if peer == null:
			continue
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			continue
		var available := peer.get_available_bytes()
		if available > 0:
			var chunk: Array = peer.get_data(available)
			if int(chunk[0]) == OK:
				var buffer: PackedByteArray = client.get("buffer")
				buffer.append_array(chunk[1])
				client["buffer"] = buffer
				client["seen"] = Time.get_ticks_msec()
		if bool(client.get("parsed", false)):
			kept.append(client)
			continue
		if Time.get_ticks_msec() - int(client.get("seen", 0)) > idle_timeout_ms:
			peer.disconnect_from_host()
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
	var peer := _peer_for(exchange)
	if peer == null:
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
	peer.put_data(bytes)
	if close_after:
		peer.disconnect_from_host()
		_drop(exchange)
	else:
		_reset_client(exchange)


func close() -> void:
	for item in _clients:
		var peer: StreamPeerTCP = (item as Dictionary).get("peer")
		if peer != null:
			peer.disconnect_from_host()
	_clients.clear()
	_ready.clear()
	if _listening:
		_server.stop()
	_listening = false


func local_port() -> int:
	if not _listening:
		return 0
	return _server.get_local_port()


func _try_parse(client: Dictionary) -> WebExchange:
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
	var peer: StreamPeerTCP = client.get("peer")
	if peer != null:
		request.remote_address = peer.get_connected_host()
	client["parsed"] = true
	return exchange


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


func _peer_for(exchange: WebExchange) -> StreamPeerTCP:
	for item in _clients:
		var client: Dictionary = item
		if client.get("exchange") == exchange:
			return client.get("peer")
	return null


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
