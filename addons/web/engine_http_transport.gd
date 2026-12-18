class_name EngineHttpTransport
extends HttpTransport

## Wraps a scriptable engine HttpServer when ClassDB has one. Current
## jaeckl/godot custom (098536f) has TCPServer and StreamPeerTLS but no
## HttpServer — listen() returns ERR_UNAVAILABLE until the engine adds it.
## Prefer this transport via @ConditionalOnClass(type_name="HttpServer").
const ENGINE_CLASS := "HttpServer"

var max_body_bytes: int = 1048576
var max_header_bytes: int = 16384
var idle_timeout_ms: int = 10000
var keep_alive: bool = false

var _server: Object = null
var _listening := false
var _ready: Array = []


static func engine_available() -> bool:
	return ClassDB.class_exists(ENGINE_CLASS)


func listen(bind: String, port: int) -> Error:
	close()
	if not engine_available():
		push_error("Web: EngineHttpTransport needs engine class %s (not present; use TcpHttpTransport)." % ENGINE_CLASS)
		return ERR_UNAVAILABLE
	_server = ClassDB.instantiate(ENGINE_CLASS)
	if _server == null:
		push_error("Web: could not instantiate %s." % ENGINE_CLASS)
		return ERR_CANT_CREATE
	_apply_limits()
	var address := bind.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	if not _server.has_method("listen"):
		push_error("Web: %s is missing listen(bind, port)." % ENGINE_CLASS)
		_server = null
		return ERR_UNAVAILABLE
	var err: Variant = _server.call("listen", address, port)
	if typeof(err) != TYPE_INT:
		push_error("Web: %s.listen must return Error." % ENGINE_CLASS)
		_server = null
		return ERR_UNAVAILABLE
	_listening = int(err) == OK
	return int(err) as Error


func poll() -> void:
	if not _listening or _server == null:
		return
	if _server.has_method("poll"):
		_server.call("poll")
	while _server.has_method("take_exchange"):
		var taken: Variant = _server.call("take_exchange")
		if taken == null:
			break
		if taken is WebExchange:
			_ready.append(taken)
		else:
			push_error("Web: %s.take_exchange must return WebExchange." % ENGINE_CLASS)
			break


func take_exchange() -> WebExchange:
	if _ready.is_empty():
		return null
	return _ready.pop_front()


func write(exchange: WebExchange) -> void:
	if exchange == null or _server == null:
		return
	if _server.has_method("write"):
		_server.call("write", exchange)


func close() -> void:
	_ready.clear()
	if _server != null and _server.has_method("close"):
		_server.call("close")
	_server = null
	_listening = false


func local_port() -> int:
	if not _listening or _server == null:
		return 0
	if _server.has_method("local_port"):
		return int(_server.call("local_port"))
	if _server.has_method("get_local_port"):
		return int(_server.call("get_local_port"))
	return 0


func _apply_limits() -> void:
	if _server == null:
		return
	if "max_body_bytes" in _server:
		_server.set("max_body_bytes", max_body_bytes)
	if "max_header_bytes" in _server:
		_server.set("max_header_bytes", max_header_bytes)
	if "idle_timeout_ms" in _server:
		_server.set("idle_timeout_ms", idle_timeout_ms)
	if "keep_alive" in _server:
		_server.set("keep_alive", keep_alive)
