class_name McpTransport
extends RefCounted

## Port for MCP peers. Stdio is v1; HTTP/SSE later.
signal message_received(line: String)


func start() -> int:
	return OK


func stop() -> void:
	pass


func poll() -> void:
	pass


func send_line(line: String) -> void:
	pass


func feed_line(line: String) -> void:
	message_received.emit(line)
