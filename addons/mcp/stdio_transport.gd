class_name StdioTransport
extends McpTransport

## Newline-delimited JSON-RPC over stdin/stdout. Feed lines for tests when
## real stdin is unavailable. Poll drains an inbound queue.
var _inbound: PackedStringArray = PackedStringArray()
var _started := false
var _stdin: FileAccess = null
var use_os_stdio := true


func start() -> int:
	_started = true
	if use_os_stdio:
		_open_stdin()
	return OK


func stop() -> void:
	_started = false
	if _stdin != null:
		_stdin = null


func poll() -> void:
	if not _started:
		return
	_drain_stdin()
	while not _inbound.is_empty():
		var line := String(_inbound[0])
		_inbound.remove_at(0)
		if line.strip_edges().is_empty():
			continue
		message_received.emit(line)


func send_line(line: String) -> void:
	var payload := line
	if not payload.ends_with("\n"):
		payload += "\n"
	printraw(payload)


func feed_line(line: String) -> void:
	_inbound.append(line)


func _open_stdin() -> void:
	# Best-effort Unix stdin. Missing path is fine — callers can feed_line.
	if not FileAccess.file_exists("/dev/stdin"):
		return
	_stdin = FileAccess.open("/dev/stdin", FileAccess.READ)


func _drain_stdin() -> void:
	if _stdin == null:
		return
	# Non-blocking read is not available on all FileAccess backends; only
	# consume when data is already buffered. Otherwise leave to feed_line.
	while _stdin.get_position() < _stdin.get_length():
		var line := _stdin.get_line()
		if line.is_empty() and _stdin.eof_reached():
			break
		_inbound.append(line)
