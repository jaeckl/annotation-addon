class_name StdioTransport
extends McpTransport

## Newline-delimited JSON-RPC over stdin/stdout. Feed lines for tests when
## real stdin is unavailable. Poll drains an inbound queue.
##
## Unix opens `/dev/stdin`. Windows (and redirected pipes) use `OS.get_stdin_*`
## on a worker thread so the main loop never blocks on ReadFile.
var _inbound: PackedStringArray = PackedStringArray()
var _started := false
var _stdin: FileAccess = null
var use_os_stdio := true
var _mutex := Mutex.new()
var _os_stdin_task := -1
var _os_line_buf := ""


func start() -> int:
	_started = true
	if use_os_stdio:
		_open_stdin()
	return OK


func stop() -> void:
	_started = false
	if _stdin != null:
		_stdin = null
	_os_stdin_task = -1


func poll() -> void:
	if not _started:
		return
	_drain_stdin()
	_mutex.lock()
	var batch := _inbound.duplicate()
	_inbound = PackedStringArray()
	_mutex.unlock()
	for line in batch:
		var text := String(line)
		if text.strip_edges().is_empty():
			continue
		message_received.emit(text)


func send_line(line: String) -> void:
	var payload := line
	if not payload.ends_with("\n"):
		payload += "\n"
	printraw(payload)


func feed_line(line: String) -> void:
	_mutex.lock()
	_inbound.append(line)
	_mutex.unlock()


func _open_stdin() -> void:
	# Best-effort Unix stdin.
	if FileAccess.file_exists("/dev/stdin"):
		_stdin = FileAccess.open("/dev/stdin", FileAccess.READ)
		return
	# Windows / redirected pipes: OS stdin API. INVALID means the GUI
	# subsystem has no stdin — leave feed_line-only (tests / no attach).
	if not OS.has_method("get_stdin_type"):
		return
	var kind: int = OS.get_stdin_type()
	if kind == OS.STD_HANDLE_INVALID:
		return
	_os_stdin_task = WorkerThreadPool.add_task(Callable(self, "_os_stdin_loop"), true, "mcp_stdio_stdin")


func _drain_stdin() -> void:
	if _stdin == null:
		return
	# Non-blocking read is not available on all FileAccess backends; only
	# consume when data is already buffered. Otherwise leave to feed_line.
	while _stdin.get_position() < _stdin.get_length():
		var line := _stdin.get_line()
		if line.is_empty() and _stdin.eof_reached():
			break
		feed_line(line)


func _os_stdin_loop() -> void:
	while _started:
		var chunk := ""
		if OS.has_method("read_string_from_stdin"):
			chunk = OS.read_string_from_stdin(4096)
		elif OS.has_method("read_buffer_from_stdin"):
			var buf: PackedByteArray = OS.read_buffer_from_stdin(4096)
			chunk = buf.get_string_from_utf8()
		if chunk.is_empty():
			OS.delay_msec(15)
			continue
		_os_line_buf += chunk
		while true:
			var nl := _os_line_buf.find("\n")
			if nl < 0:
				break
			var line := _os_line_buf.substr(0, nl).strip_edges()
			_os_line_buf = _os_line_buf.substr(nl + 1)
			if not line.is_empty():
				feed_line(line)
