class_name HttpTestClient
extends RefCounted

## In-process client. It calls Dispatcher and never opens a port.
var dispatcher: Dispatcher
var adapter: Object
var principal: WebPrincipal
var _method: String = "GET"
var _path: String = "/"
var _query: Dictionary = {}
var _headers: Dictionary = {}
var _body: PackedByteArray = PackedByteArray()
var _content_type: String = ""
var _remote_address: String = "127.0.0.1"
var _result: HttpTestResult


func _init(request_dispatcher: Dispatcher = null, runner: Object = null) -> void:
	dispatcher = request_dispatcher
	adapter = runner


## Object.get already owns the name get, so the GET verb is get_request.
func get_request(path: String) -> HttpTestClient:
	return _start("GET", path)


func post(path: String) -> HttpTestClient:
	return _start("POST", path)


func put(path: String) -> HttpTestClient:
	return _start("PUT", path)


func patch(path: String) -> HttpTestClient:
	return _start("PATCH", path)


func delete(path: String) -> HttpTestClient:
	return _start("DELETE", path)


func options(path: String) -> HttpTestClient:
	return _start("OPTIONS", path)


func param(name: String, value: String) -> HttpTestClient:
	_query[name] = value
	return self


func header(name: String, value: String) -> HttpTestClient:
	_headers[name.strip_edges().to_lower()] = value
	return self


func content_type(value: String) -> HttpTestClient:
	_content_type = value
	_headers["content-type"] = value
	return self


func body(value: Variant) -> HttpTestClient:
	if value is PackedByteArray:
		_body = value
	elif value is String:
		_body = String(value).to_utf8_buffer()
	else:
		_body = JSON.stringify(value).to_utf8_buffer()
		if _content_type.is_empty():
			content_type("application/json")
	return self


func remote_address(address: String) -> HttpTestClient:
	_remote_address = address
	return self


func exchange() -> HttpTestResult:
	_send()
	return _result


func expect_status(code: int) -> HttpTestClient:
	_send()
	_result.expect_status(code)
	return self


func expect_json(key: String, value: Variant) -> HttpTestClient:
	_send()
	_result.expect_json(key, value)
	return self


func reset() -> void:
	_result = null


func _start(method: String, path: String) -> HttpTestClient:
	_method = method
	_path = path
	_query = {}
	_headers = {}
	_body = PackedByteArray()
	_content_type = ""
	_remote_address = "127.0.0.1"
	_result = null
	return self


func _send() -> void:
	if _result != null:
		return
	var request := WebRequest.new()
	request.method = _method
	request.path = _path
	request.query = _query.duplicate()
	request.headers = _headers.duplicate()
	request.body = _body
	request.content_type = _content_type
	request.remote_address = _remote_address
	var exchange := WebExchange.new()
	exchange.request = request
	if principal != null:
		exchange.set_attribute("principal", principal)
	if dispatcher == null:
		exchange.response.status = 500
		exchange.response.text("Web: HttpTestClient has no dispatcher.", 500)
	else:
		dispatcher.dispatch(exchange)
	_result = HttpTestResult.new(exchange.response, adapter)
	_result.exchange = exchange
