class_name Dispatcher
extends RefCounted

## Matches one request, binds arguments, calls the published controller, and writes the response.
var registry: MappingRegistry
var error_detail: bool = false
var cors_enabled: bool = false
var codec: WebJsonCodec
var filters: Array = []
var fault_handlers: Array = []
## Optional Requests product; opens request scope around dispatch.
var requests: Requests = null


func _init(mapping_registry: MappingRegistry = null) -> void:
	registry = mapping_registry if mapping_registry != null else MappingRegistry.new()
	codec = WebJsonCodec.new()


func handle(request: WebRequest) -> WebResponse:
	var exchange := WebExchange.new()
	exchange.request = request
	dispatch(exchange)
	return exchange.response


func set_filters(items: Array) -> void:
	filters = items.duplicate()
	filters.sort_custom(func(a, b): return int(a.order) < int(b.order))


func add_fault_handler(instance: Object, method_name: StringName) -> void:
	fault_handlers.append({"instance": instance, "method": method_name})


func dispatch(exchange: WebExchange) -> void:
	if exchange == null or exchange.request == null:
		return
	if exchange.response == null:
		exchange.response = WebResponse.new()
	var opened := false
	if requests != null:
		opened = requests.open(exchange)
	RequestScopeContext.open(exchange)
	_dispatch_inner(exchange)
	RequestScopeContext.close()
	if opened and requests != null:
		requests.close()


func _dispatch_inner(exchange: WebExchange) -> void:
	var request := exchange.request
	var path := MappingCompiler.new().normalize_path(request.path)
	if path.is_empty():
		_fail(exchange, 400, "Bad path.")
		return
	request.path = path
	if not _run_filters(exchange):
		return
	if exchange.aborted:
		return
	if request.method == "OPTIONS" and _preflight(exchange):
		return
	var matched := registry.match_path(request.method, path)
	var status := int(matched.get("status", 404))
	if status == 404:
		_fail(exchange, 404, "No route.")
		return
	if status == 405:
		var allow: PackedStringArray = matched.get("allow", PackedStringArray())
		exchange.response.header("allow", ", ".join(allow))
		_fail(exchange, 405, "Method not allowed.")
		return
	var row: Dictionary = matched.get("row", {})
	request.path_vars = row.get("path_vars", {})
	if request.path_vars.has("/"):
		request.path_vars.erase("/")
	var is_websocket_row: bool = row.get("websocket", false) == true
	var wants_upgrade: bool = exchange.attribute("websocket_upgrade") == true
	if is_websocket_row:
		if not wants_upgrade:
			_fail(exchange, 426, "Upgrade Required.")
			_apply_cors(exchange, row)
			return
	elif wants_upgrade and not is_websocket_row:
		_fail(exchange, 400, "Not a WebSocket route.")
		_apply_cors(exchange, row)
		return
	if not is_websocket_row and not _accepts(request, String(row.get("produces", "application/json"))):
		_fail(exchange, 406, "Not acceptable.")
		_apply_cors(exchange, row)
		return
	var bound := _bind(exchange, row)
	if bound == null:
		_apply_cors(exchange, row)
		return
	var controller: Object = row.get("controller")
	var method := StringName(String(row.get("method", "")))
	if controller == null or not is_instance_valid(controller):
		_fail(exchange, 500, "Controller is gone.")
		_apply_cors(exchange, row)
		return
	var result: Variant = controller.callv(method, bound)
	if _suspended(result):
		push_error("Web: %s.%s cannot await." % [row.get("label", "?"), method])
		_fail(exchange, 500, "Handler cannot await.")
		_apply_cors(exchange, row)
		return
	if is_websocket_row:
		exchange.response.status = 101
		_apply_cors(exchange, row)
		return
	_write(exchange, row, result)
	_apply_cors(exchange, row)


func _run_filters(exchange: WebExchange) -> bool:
	for item in filters:
		var filter := item as WebFilter
		if filter == null:
			continue
		if not filter.filter(exchange):
			return false
		if exchange.aborted:
			return false
	return true


func _preflight(exchange: WebExchange) -> bool:
	var request := exchange.request
	var wanted := request.header("access-control-request-method").to_upper()
	if wanted.is_empty():
		return false
	var matched := registry.match_path(wanted, request.path)
	if int(matched.get("status", 404)) != 200:
		return false
	var row: Dictionary = matched.get("row", {})
	var cors: Dictionary = _cors_for(row)
	if cors.is_empty():
		return false
	exchange.response.empty(204)
	_write_cors(exchange, cors, true)
	return true


func _bind(exchange: WebExchange, row: Dictionary) -> Variant:
	var args: Array = []
	var request := exchange.request
	for item in row.get("params", []):
		var param: Dictionary = item
		var source := String(param.get("source", ""))
		match source:
			"exchange":
				args.append(exchange)
			"request":
				args.append(request)
			"path":
				var path_name := String(param.get("name", ""))
				if not request.path_vars.has(path_name):
					_fail(exchange, 400, "Missing path %s." % path_name)
					return null
				var converted: Variant = _convert(String(request.path_vars[path_name]), param, exchange)
				if converted == null and exchange.response.status == 400 and exchange.response.body.size() > 0:
					return null
				args.append(converted)
			"query":
				var query_name := String(param.get("name", ""))
				if not request.query.has(query_name):
					if bool(param.get("required", true)):
						_fail(exchange, 400, "Missing query %s." % query_name)
						return null
					var fallback := String(param.get("default", ""))
					if fallback.is_empty():
						args.append(_empty_for(int(param.get("type", TYPE_NIL))))
					else:
						var converted_default: Variant = _convert(fallback, param, exchange)
						if exchange.response.status == 400 and exchange.response.body.size() > 0:
							return null
						args.append(converted_default)
				else:
					var raw: Variant = request.query[query_name]
					var text := String(raw[0]) if raw is Array and not (raw as Array).is_empty() else String(raw)
					var converted_query: Variant = _convert(text, param, exchange)
					if exchange.response.body.size() > 0 and exchange.response.status == 400:
						return null
					args.append(converted_query)
			"header":
				var header_name := String(param.get("name", ""))
				var header_value := request.header(header_name)
				if header_value.is_empty():
					if bool(param.get("required", true)):
						_fail(exchange, 400, "Missing header %s." % header_name)
						return null
					var header_default := String(param.get("default", ""))
					if header_default.is_empty():
						args.append(_empty_for(int(param.get("type", TYPE_NIL))))
					else:
						args.append(_convert(header_default, param, exchange))
						if exchange.response.status == 400 and exchange.response.body.size() > 0:
							return null
				else:
					var converted_header: Variant = _convert(header_value, param, exchange)
					if exchange.response.status == 400 and exchange.response.body.size() > 0:
						return null
					args.append(converted_header)
			"body":
				var body_value: Variant = _read_body(exchange, row, param)
				if exchange.response.status >= 400 and exchange.response.body.size() > 0:
					return null
				args.append(body_value)
			"part":
				var part_value: Variant = _read_part(exchange, row, param)
				if exchange.response.status >= 400 and exchange.response.body.size() > 0:
					return null
				args.append(part_value)
			"principal":
				var principal: Variant = exchange.attribute("principal")
				if principal is WebPrincipal:
					args.append(principal)
				else:
					args.append(null)
			"websocket":
				var session: Variant = exchange.attribute("websocket_session")
				if session is WebSocketSession:
					args.append(session)
				else:
					_fail(exchange, 500, "WebSocket session missing.")
					return null
			_:
				_fail(exchange, 500, "Unknown bind source.")
				return null
	return args


func _multipart(exchange: WebExchange) -> Dictionary:
	var cached: Variant = exchange.attribute("multipart")
	if cached is Dictionary:
		return cached as Dictionary
	var parsed := MultipartSupport.parse(exchange.request.body, exchange.request.content_type)
	exchange.set_attribute("multipart", parsed)
	return parsed


func _read_part(exchange: WebExchange, row: Dictionary, param: Dictionary) -> Variant:
	var request := exchange.request
	var required := bool(param.get("required", true))
	var part_name := String(param.get("name", ""))
	if request.content_type.strip_edges().is_empty() or not MultipartSupport.is_multipart(request.content_type):
		_fail(exchange, 415, "Content-Type must be multipart/form-data.")
		return null
	var consumes := String(row.get("consumes", "multipart/form-data"))
	if not consumes.is_empty() and not MultipartSupport.is_multipart(consumes) and not MultipartSupport.is_multipart(request.content_type):
		_fail(exchange, 415, "Unsupported media type.")
		return null
	var parsed := _multipart(exchange)
	var fields: Dictionary = parsed.get("fields", {})
	var files: Dictionary = parsed.get("files", {})
	if files.has(part_name):
		var file: Dictionary = files[part_name]
		var wanted := int(param.get("type", TYPE_NIL))
		if wanted == TYPE_DICTIONARY or String(param.get("type_class", "")) == "Dictionary":
			return file
		if wanted == TYPE_STRING or wanted == TYPE_NIL:
			return String(file.get("text", ""))
		if wanted == TYPE_PACKED_BYTE_ARRAY:
			return file.get("bytes", PackedByteArray())
		return file
	if fields.has(part_name):
		var text := String(fields[part_name])
		return _convert(text, param, exchange)
	if required:
		_fail(exchange, 400, "Missing part %s." % part_name)
		return null
	return _empty_for(int(param.get("type", TYPE_NIL)))


func _read_body(exchange: WebExchange, row: Dictionary, param: Dictionary) -> Variant:
	var request := exchange.request
	var required := bool(param.get("required", true))
	var body_script: GDScript = param.get("body_script") as GDScript
	if request.body.is_empty():
		if required:
			_fail(exchange, 400, "Missing body.")
			return null
		if body_script != null:
			return body_script.new()
		return {} if int(param.get("type", TYPE_NIL)) == TYPE_DICTIONARY else []
	if request.content_type.strip_edges().is_empty():
		_fail(exchange, 415, "Content-Type must be application/json.")
		return null
	if MultipartSupport.is_multipart(request.content_type):
		_fail(exchange, 415, "Use @RequestPart for multipart bodies.")
		return null
	if not JsonSupport.is_json(request.content_type):
		_fail(exchange, 415, "Content-Type must be application/json.")
		return null
	var consumes := String(row.get("consumes", "application/json"))
	if not consumes.is_empty() and not JsonSupport.is_json(consumes) and consumes != request.content_type:
		_fail(exchange, 415, "Unsupported media type.")
		return null
	if body_script != null:
		if codec == null or not codec.supports_objects():
			push_error("Web: object @RequestBody needs a Mapper codec.")
			_fail(exchange, 500, "Object body is unavailable." if error_detail else "Internal error.")
			return null
		var instance := codec.read_object(body_script, request.body)
		if instance == null:
			_fail(exchange, 400, "Body is not JSON for %s." % param.get("type_class", "object"))
			return null
		var violations := codec.validate_object(instance)
		if not violations.is_empty():
			_fail(exchange, 400, "Validation failed.", violations)
			return null
		return instance
	var parsed: Variant = JsonSupport.parse(request.body)
	var wanted := int(param.get("type", TYPE_NIL))
	if wanted == TYPE_DICTIONARY and not (parsed is Dictionary):
		_fail(exchange, 400, "Body must be a JSON object.")
		return null
	if wanted == TYPE_ARRAY and not (parsed is Array):
		_fail(exchange, 400, "Body must be a JSON array.")
		return null
	if parsed == null:
		_fail(exchange, 400, "Body is not JSON.")
		return null
	return parsed


func _convert(text: String, param: Dictionary, exchange: WebExchange) -> Variant:
	var type_code := int(param.get("type", TYPE_NIL))
	if type_code == TYPE_NIL or type_code == TYPE_STRING:
		return text
	if type_code == TYPE_STRING_NAME:
		return StringName(text)
	if type_code == TYPE_INT:
		if not text.is_valid_int():
			_fail(exchange, 400, "%s must be an int." % param.get("name", "value"))
			return null
		return text.to_int()
	if type_code == TYPE_FLOAT:
		if not text.is_valid_float():
			_fail(exchange, 400, "%s must be a float." % param.get("name", "value"))
			return null
		return text.to_float()
	if type_code == TYPE_BOOL:
		var lowered := text.strip_edges().to_lower()
		if lowered != "true" and lowered != "false":
			_fail(exchange, 400, "%s must be true or false." % param.get("name", "value"))
			return null
		return lowered == "true"
	_fail(exchange, 400, "%s has an unsupported type." % param.get("name", "value"))
	return null


func _empty_for(type_code: int) -> Variant:
	match type_code:
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		TYPE_STRING_NAME:
			return &""
		_:
			return ""


func _write(exchange: WebExchange, row: Dictionary, result: Variant) -> void:
	var status := int(row.get("status", 200))
	if result is WebResponse:
		var given := result as WebResponse
		exchange.response.status = given.status
		exchange.response.headers = given.headers
		exchange.response.body = given.body
		return
	if result is ResponseEntity:
		_write_entity(exchange, result as ResponseEntity)
		return
	if result is WebFault:
		_write_fault(exchange, result as WebFault)
		return
	if result == null:
		if bool(row.get("return_void", false)):
			exchange.response.empty(204 if status == 200 else status)
			return
		_fail(exchange, 404, "Not found.")
		return
	if result is PackedByteArray:
		exchange.response.status = status
		exchange.response.body = result as PackedByteArray
		if not exchange.response.headers.has("content-type"):
			exchange.response.header("content-type", String(row.get("produces", "application/octet-stream")))
		return
	var produces := String(row.get("produces", "application/json"))
	if result is String and JsonSupport.is_html(produces):
		exchange.response.html(result as String, status)
		return
	if result is String and JsonSupport.media_type(produces) == "text/plain":
		exchange.response.text(result as String, status)
		return
	if result is Dictionary or result is Array or result is String or result is int or result is float or result is bool:
		exchange.response.json(result, status)
		return
	if result is Object:
		if codec == null or not codec.supports_objects():
			push_error("Web: %s.%s returned an object without a Mapper codec." % [row.get("label", "?"), row.get("method", "?")])
			_fail(exchange, 500, "Object return is unavailable." if error_detail else "Internal error.")
			return
		var bytes := codec.write_object(result as Object)
		if bytes.is_empty():
			push_error("Web: %s.%s could not write JSON." % [row.get("label", "?"), row.get("method", "?")])
			_fail(exchange, 500, "Object return failed." if error_detail else "Internal error.")
			return
		exchange.response.status = status
		exchange.response.headers["content-type"] = "application/json"
		exchange.response.body = bytes
		return
	push_error("Web: %s.%s returned an unsupported value." % [row.get("label", "?"), row.get("method", "?")])
	_fail(exchange, 500, "Handler returned an unsupported value." if error_detail else "Internal error.")


func _write_fault(exchange: WebExchange, fault: WebFault) -> void:
	if fault.path.is_empty() and exchange.request != null:
		fault.path = exchange.request.path
	exchange.set_attribute("fault", fault)
	for item in fault_handlers:
		var record: Dictionary = item
		var instance: Object = record.get("instance")
		var method := StringName(String(record.get("method", "")))
		if instance == null or not is_instance_valid(instance) or method == StringName():
			continue
		var mapped: Variant = instance.call(method, fault)
		if mapped == null:
			continue
		if mapped is ResponseEntity:
			_write_entity(exchange, mapped as ResponseEntity)
			return
		if mapped is WebResponse:
			var given := mapped as WebResponse
			exchange.response.status = given.status
			exchange.response.headers = given.headers
			exchange.response.body = given.body
			return
		if mapped is Dictionary or mapped is Array:
			exchange.response.json(mapped, fault.status)
			return
		if mapped is WebFault:
			fault = mapped as WebFault
			break
	exchange.response.json(fault.to_body(), fault.status)


func _write_entity(exchange: WebExchange, entity: ResponseEntity) -> void:
	exchange.response.status = entity.status
	for key in entity.headers:
		exchange.response.header(String(key), String(entity.headers[key]))
	var value: Variant = entity.body
	if value == null:
		exchange.response.body = PackedByteArray()
		return
	if value is PackedByteArray:
		exchange.response.body = value
		return
	if value is Dictionary or value is Array or value is String or value is int or value is float or value is bool:
		exchange.response.json(value, entity.status)
		return
	if value is Object:
		if codec != null and codec.supports_objects():
			var bytes := codec.write_object(value as Object)
			if not bytes.is_empty():
				exchange.response.status = entity.status
				exchange.response.headers["content-type"] = "application/json"
				exchange.response.body = bytes
				return
		push_error("Web: ResponseEntity body object needs a Mapper codec.")
		_fail(exchange, 500, "Object body failed." if error_detail else "Internal error.")
		return
	push_error("Web: ResponseEntity body type is unsupported.")
	_fail(exchange, 500, "Unsupported entity body." if error_detail else "Internal error.")


func _accepts(request: WebRequest, produces: String) -> bool:
	var accept := request.header("accept")
	if accept.is_empty() or accept.find("*/*") != -1:
		return true
	var wanted := produces.strip_edges().to_lower()
	if wanted.is_empty():
		wanted = "application/json"
	return accept.to_lower().find(wanted) != -1


func _cors_for(row: Dictionary) -> Dictionary:
	var cors: Dictionary = row.get("cors", {})
	if not cors.is_empty():
		return cors
	if cors_enabled:
		return {
			"origins": ["*"],
			"methods": [],
			"headers": [],
			"allow_credentials": false,
			"max_age": 1800,
		}
	return {}


func _apply_cors(exchange: WebExchange, row: Dictionary) -> void:
	var cors := _cors_for(row)
	if cors.is_empty():
		return
	_write_cors(exchange, cors, false)


func _write_cors(exchange: WebExchange, cors: Dictionary, preflight: bool) -> void:
	var origin := exchange.request.header("origin")
	var allowed: Array = cors.get("origins", [])
	var allow_credentials := bool(cors.get("allow_credentials", false))
	var allow_origin := ""
	if allowed.has("*") and not allow_credentials:
		allow_origin = "*"
	elif not origin.is_empty() and allowed.has(origin):
		allow_origin = origin
	if allow_origin.is_empty():
		return
	exchange.response.header("access-control-allow-origin", allow_origin)
	if allow_credentials:
		exchange.response.header("access-control-allow-credentials", "true")
	if preflight:
		var methods: Array = cors.get("methods", [])
		if methods.is_empty():
			var requested := exchange.request.header("access-control-request-method").to_upper()
			methods = [requested, "OPTIONS"] if not requested.is_empty() else ["GET", "POST", "OPTIONS"]
		exchange.response.header("access-control-allow-methods", ", ".join(PackedStringArray(methods)))
		var headers: Array = cors.get("headers", [])
		if headers.is_empty():
			var requested_headers := exchange.request.header("access-control-request-headers")
			if not requested_headers.is_empty():
				exchange.response.header("access-control-allow-headers", requested_headers)
		else:
			exchange.response.header("access-control-allow-headers", ", ".join(PackedStringArray(headers)))
		exchange.response.header("access-control-max-age", str(int(cors.get("max_age", 1800))))


func _fail(exchange: WebExchange, status: int, message: String, violations: Array = []) -> void:
	var path := exchange.request.path if exchange.request != null else ""
	var fault := WebFault.new(status, JsonSupport.reason(status), message, path)
	fault.violations = violations
	_write_fault(exchange, fault)


func _suspended(value: Variant) -> bool:
	return value is Object and value.get_class() == "GDScriptFunctionState"
