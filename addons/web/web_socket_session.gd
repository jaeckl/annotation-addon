class_name WebSocketSession
extends RefCounted

## One accepted WebSocket after HTTP 101. Frames on a raw StreamPeer.
## Outbound messages queue until mark_open() after the 101 response is written.
var stream: StreamPeer
var path: String = ""
var query: Dictionary = {}
var headers: Dictionary = {}
var remote_address: String = ""
var _buffer: PackedByteArray = PackedByteArray()
var _closed := false
var _opened := false
var _inbox: Array = []
var _pending: Array = []


func _init(peer: StreamPeer = null) -> void:
	stream = peer


func mark_open() -> void:
	_opened = true
	for item in _pending:
		if stream != null:
			stream.put_data(item as PackedByteArray)
	_pending.clear()


func send_text(text: String) -> Error:
	return _send(WebSocketFraming.encode_text(text))


func send_bytes(bytes: PackedByteArray) -> Error:
	return _send(WebSocketFraming.encode_binary(bytes))


func poll() -> void:
	if _closed or stream == null or not _opened:
		return
	var available := stream.get_available_bytes()
	if available > 0:
		var chunk: Array = stream.get_data(available)
		if int(chunk[0]) == OK:
			_buffer.append_array(chunk[1])
	while true:
		var decoded := WebSocketFraming.try_decode(_buffer)
		if decoded.is_empty():
			break
		var consumed := int(decoded.get("consumed", 0))
		_buffer = _buffer.slice(consumed)
		var opcode := int(decoded.get("opcode", 0))
		var payload: PackedByteArray = decoded.get("payload", PackedByteArray())
		match opcode:
			WebSocketFraming.OP_TEXT:
				_inbox.append(payload.get_string_from_utf8())
			WebSocketFraming.OP_CLOSE:
				_closed = true
				return
			WebSocketFraming.OP_PING:
				stream.put_data(WebSocketFraming.encode_pong(payload))
			_:
				pass


func close(code: int = 1000, reason: String = "") -> void:
	if stream != null and not _closed:
		_send(WebSocketFraming.encode_close(code, reason))
	_closed = true


func is_open() -> bool:
	return _opened and not _closed and stream != null


func take_text() -> String:
	poll()
	if _inbox.is_empty():
		return ""
	return String(_inbox.pop_front())


func _send(frame: PackedByteArray) -> Error:
	if _closed or stream == null:
		return ERR_UNAVAILABLE
	if not _opened:
		_pending.append(frame)
		return OK
	return stream.put_data(frame)
