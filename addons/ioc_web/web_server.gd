class_name WebServer
extends Node

## Polls the transport on the main thread and writes dispatcher responses.
## PROCESS_MODE_ALWAYS so a paused tree still serves HTTP.
var transport: HttpTransport
var dispatcher: Dispatcher
var properties: WebProperties
var _started := false
var _failed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start()


func _process(_delta: float) -> void:
	if not _started or transport == null or dispatcher == null:
		return
	transport.poll()
	while true:
		var exchange := transport.take_exchange()
		if exchange == null:
			break
		# WebSocket handlers may write frames; complete HTTP 101 first.
		if not exchange.aborted and exchange.attribute("websocket_upgrade") == true:
			transport.write(exchange)
			dispatcher.dispatch(exchange)
			continue
		if not exchange.aborted:
			dispatcher.dispatch(exchange)
		transport.write(exchange)


func _exit_tree() -> void:
	if transport != null:
		transport.close()
	_started = false


func _start() -> void:
	if _started or _failed:
		return
	if properties == null or not properties.enabled:
		return
	if transport == null or dispatcher == null:
		push_error("Web: server is missing a transport or dispatcher.")
		_failed = true
		return
	if transport is TcpHttpTransport:
		var tcp := transport as TcpHttpTransport
		tcp.max_body_bytes = properties.max_body_bytes
		tcp.max_header_bytes = properties.max_header_bytes
		tcp.idle_timeout_ms = properties.idle_timeout_ms
		tcp.keep_alive = properties.keep_alive
		tcp.ssl_enabled = properties.ssl
		tcp.ssl_key_path = properties.ssl_key
		tcp.ssl_cert_path = properties.ssl_cert
	elif transport is EngineHttpTransport:
		var engine := transport as EngineHttpTransport
		engine.max_body_bytes = properties.max_body_bytes
		engine.max_header_bytes = properties.max_header_bytes
		engine.idle_timeout_ms = properties.idle_timeout_ms
		engine.keep_alive = properties.keep_alive
	var err := transport.listen(properties.address, properties.port)
	if err != OK:
		push_error("Web: listen failed on %s:%s." % [properties.address, properties.port])
		_failed = true
		return
	_started = true
	dispatcher.error_detail = properties.error_detail
	dispatcher.cors_enabled = properties.cors_enabled
