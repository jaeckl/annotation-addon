class_name Dispatcher
extends RefCounted

## Matches one request, binds arguments, calls the published controller, and writes the response.
var registry: MappingRegistry
var error_detail: bool = false


func _init(mapping_registry: MappingRegistry = null) -> void:
	registry = mapping_registry if mapping_registry != null else MappingRegistry.new()


func handle(request: WebRequest) -> WebResponse:
	var exchange := WebExchange.new()
	exchange.request = request
	dispatch(exchange)
	return exchange.response


func dispatch(exchange: WebExchange) -> void:
	if exchange == null or exchange.request == null:
		return
	if exchange.response == null:
		exchange.response = WebResponse.new()
	var request := exchange.request
	var path := MappingCompiler.new().normalize_path(request.path)
	if path.is_empty():
		_fail(exchange, 400, "Bad path.")
		return
	request.path = path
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
	if not _accepts(request, String(row.get("produces", "application/json"))):
		_fail(exchange, 406, "Not acceptable.")
		return
	var bound := _bind(exchange, row)
	if bound == null:
		return
	var controller: Object = row.get("controller")
	var method := StringName(String(row.get("method", "")))
	if controller == null or not is_instance_valid(controller):
		_fail(exchange, 500, "Controller is gone.")
		return
	var result: Variant = controller.callv(method, bound)
	if _suspended(result):
		push_error("Web: %s.%s cannot await." % [row.get("label", "?"), method])
		_fail(exchange, 500, "Handler cannot await.")
		return
	_write(exchange, row, result)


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
						if exchange.response.status == 400 and exchange.response.body.size() > 0 and exchange.response.status != 200:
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
			_:
				_fail(exchange, 500, "Unknown bind source.")
				return null
	return args


func _read_body(exchange: WebExchange, row: Dictionary, param: Dictionary) -> Variant:
	var request := exchange.request
	var required := bool(param.get("required", true))
	if request.body.is_empty():
		if required:
			_fail(exchange, 400, "Missing body.")
			return null
		return {} if int(param.get("type", TYPE_NIL)) == TYPE_DICTIONARY else []
	if request.content_type.strip_edges().is_empty() or not JsonSupport.is_json(request.content_type):
		_fail(exchange, 415, "Content-Type must be application/json.")
		return null
	var consumes := String(row.get("consumes", "application/json"))
	if not consumes.is_empty() and not JsonSupport.is_json(consumes) and consumes != request.content_type:
		_fail(exchange, 415, "Unsupported media type.")
		return null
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
	if result == null:
		if bool(row.get("return_void", false)):
			exchange.response.empty(204 if status == 200 else status)
			return
		_fail(exchange, 404, "Not found.")
		return
	if result is Dictionary or result is Array or result is String or result is int or result is float or result is bool:
		exchange.response.json(result, status)
		return
	push_error("Web: %s.%s returned an unsupported value." % [row.get("label", "?"), row.get("method", "?")])
	_fail(exchange, 500, "Handler returned an unsupported value." if error_detail else "Internal error.")


func _accepts(request: WebRequest, produces: String) -> bool:
	var accept := request.header("accept")
	if accept.is_empty() or accept.find("*/*") != -1:
		return true
	var wanted := produces.strip_edges().to_lower()
	if wanted.is_empty():
		wanted = "application/json"
	return accept.to_lower().find(wanted) != -1


func _fail(exchange: WebExchange, status: int, message: String) -> void:
	var path := exchange.request.path if exchange.request != null else ""
	exchange.response.json(JsonSupport.error_body(status, JsonSupport.reason(status), message, path), status)


func _suspended(value: Variant) -> bool:
	return value is Object and value.get_class() == "GDScriptFunctionState"
