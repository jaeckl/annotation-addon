class_name McpApplication
extends Node

## Attaches StdioTransport and polls the MCP session on the main thread.
## PROCESS_MODE_ALWAYS so a paused tree still serves tools.
var session: McpSession
var properties: McpProperties
var transport: StdioTransport = null
var _started := false
var _failed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	start_if_needed()


func _process(_delta: float) -> void:
	if not _started or session == null:
		return
	session.poll()


func _exit_tree() -> void:
	if transport != null:
		transport.stop()
	_started = false


func start_if_needed() -> void:
	if _started or _failed:
		return
	if properties == null or not properties.enabled:
		return
	if session == null:
		push_error("Mcp: session is missing.")
		_failed = true
		return
	if registry_empty():
		# Still allow initialize with zero tools; warn once.
		push_warning("Mcp: enabled with no tools registered.")
	transport = StdioTransport.new()
	session.attach(transport)
	session.error_detail = properties.error_detail
	var err := transport.start()
	if err != OK:
		push_error("Mcp: stdio transport failed to start.")
		_failed = true
		return
	_started = true


func registry_empty() -> bool:
	if session == null or session.registry == null:
		return true
	return session.registry.tools.is_empty()
