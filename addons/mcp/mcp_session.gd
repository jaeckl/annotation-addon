class_name McpSession
extends RefCounted

## JSON-RPC 2.0 MCP session: initialize, tools/list, tools/call.
const PROTOCOL_VERSION := "2024-11-05"

var registry: McpRegistry
var properties: Object = null
var transport: McpTransport = null
var binder := McpBinder.new()
var initialized := false
var client_initialized := false
var error_detail := false


func _init(tool_registry: McpRegistry = null) -> void:
	registry = tool_registry


func attach(transport_peer: McpTransport) -> void:
	transport = transport_peer
	if transport != null:
		transport.message_received.connect(_on_transport_message)


func poll() -> void:
	if transport != null:
		transport.poll()


func handle_message(message: Dictionary) -> Dictionary:
	if message.is_empty():
		return {}
	if message.has("method"):
		return _handle_request(message)
	return {}


func initialize_result() -> Dictionary:
	return _initialize({})


func list_tools_result() -> Dictionary:
	return {"tools": registry.tool_descriptors() if registry != null else []}


func call_tool_result(tool_name: String, arguments: Dictionary = {}) -> Dictionary:
	return _tools_call({"name": tool_name, "arguments": arguments})


func _on_transport_message(line: String) -> void:
	var parsed: Variant = JSON.parse_string(line)
	if typeof(parsed) != TYPE_DICTIONARY:
		_send_error(null, -32700, "Parse error")
		return
	var message: Dictionary = parsed
	if message.has("method"):
		var response := _handle_request(message)
		if not response.is_empty() and transport != null:
			transport.send_line(JSON.stringify(response))


func _handle_request(message: Dictionary) -> Dictionary:
	var method := String(message.get("method", ""))
	var id: Variant = message.get("id")
	var params: Dictionary = {}
	if typeof(message.get("params")) == TYPE_DICTIONARY:
		params = message.get("params")
	# Notifications have no id.
	var is_notification := not message.has("id")
	match method:
		"initialize":
			var result := _initialize(params)
			initialized = true
			if is_notification:
				return {}
			return _rpc_result(id, result)
		"notifications/initialized":
			client_initialized = true
			return {}
		"tools/list":
			if is_notification:
				return {}
			return _rpc_result(id, list_tools_result())
		"tools/call":
			if is_notification:
				return {}
			return _rpc_result(id, _tools_call(params))
		"ping":
			if is_notification:
				return {}
			return _rpc_result(id, {})
		_:
			if is_notification:
				return {}
			return _rpc_error(id, -32601, "Method not found: %s" % method)


func _initialize(params: Dictionary) -> Dictionary:
	var server_name := _server_name()
	var server_version := _server_version()
	var protocol := PROTOCOL_VERSION
	if properties != null and properties.get("protocol_version") != null:
		var configured := String(properties.get("protocol_version"))
		if not configured.is_empty():
			protocol = configured
	return {
		"protocolVersion": protocol,
		"capabilities": {
			"tools": {},
		},
		"serverInfo": {
			"name": server_name,
			"version": server_version,
		},
	}


func _tools_call(params: Dictionary) -> Dictionary:
	var tool_name := String(params.get("name", "")).strip_edges()
	var arguments: Dictionary = {}
	if typeof(params.get("arguments")) == TYPE_DICTIONARY:
		arguments = params.get("arguments")
	if registry == null:
		return _tool_error("Mcp: registry is missing.")
	var row := registry.get_tool(tool_name)
	if row == null:
		return _tool_error("Mcp: unknown tool '%s'." % tool_name)
	var exchange := McpExchange.new()
	exchange.tool_name = tool_name
	exchange.arguments = arguments
	exchange.session = self
	var bound := binder.bind(row, arguments, exchange)
	if not bool(bound.get("ok", false)):
		return _tool_error(String(bound.get("message", "Mcp: bind failed.")))
	if not row.callable.is_valid():
		return _tool_error("Mcp: tool '%s' is not callable." % tool_name)
	var args: Array = bound.get("args", [])
	var value: Variant = row.callable.callv(args)
	return _tool_success(value)


func _tool_success(value: Variant) -> Dictionary:
	## Vision-ready: image exports become MCP image content (plus slim text meta).
	if typeof(value) == TYPE_DICTIONARY:
		var as_dict: Dictionary = value
		if _is_prebuilt_content(as_dict):
			return {
				"content": as_dict.get("content"),
				"isError": bool(as_dict.get("isError", false)),
			}
		if _is_image_export(as_dict):
			return {
				"content": _image_content_blocks(as_dict),
				"isError": false,
			}
	var text := _format_result(value)
	return {
		"content": [{"type": "text", "text": text}],
		"isError": false,
	}


func _tool_error(message: String) -> Dictionary:
	return {
		"content": [{"type": "text", "text": message}],
		"isError": true,
	}


func _is_prebuilt_content(value: Dictionary) -> bool:
	## Authors may return { content: [blocks...], isError? } already shaped.
	if not value.has("content"):
		return false
	var content: Variant = value.get("content")
	if typeof(content) != TYPE_ARRAY or (content as Array).is_empty():
		return false
	var first: Variant = (content as Array)[0]
	return typeof(first) == TYPE_DICTIONARY and String(first.get("type", "")) != ""


func _is_image_export(value: Dictionary) -> bool:
	var mime := _image_mime(value)
	if not mime.begins_with("image/"):
		return false
	return not _image_data(value).is_empty()


func _image_mime(value: Dictionary) -> String:
	var mime := String(value.get("mimeType", ""))
	if mime.is_empty():
		mime = String(value.get("mime", ""))
	return mime.strip_edges()


func _image_data(value: Dictionary) -> String:
	var data := String(value.get("data", ""))
	if data.is_empty():
		data = String(value.get("png_base64", ""))
	return data.strip_edges()


func _image_content_blocks(value: Dictionary) -> Array:
	var mime := _image_mime(value)
	var data := _image_data(value)
	var blocks: Array = [
		{
			"type": "image",
			"mimeType": mime,
			"data": data,
		},
	]
	## Slim text metadata (no base64) so agents still get size / ok flags.
	var meta := value.duplicate()
	meta.erase("data")
	meta.erase("png_base64")
	if not meta.has("mimeType"):
		meta["mimeType"] = mime
	if not meta.has("mime"):
		meta["mime"] = mime
	blocks.append({"type": "text", "text": JSON.stringify(meta)})
	return blocks


func _format_result(value: Variant) -> String:
	if value == null:
		return ""
	match typeof(value):
		TYPE_STRING, TYPE_STRING_NAME:
			return String(value)
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT:
			return str(value)
		TYPE_DICTIONARY, TYPE_ARRAY:
			return JSON.stringify(value)
		_:
			return str(value)


func _server_name() -> String:
	if properties != null:
		var from_props := String(properties.get("server_name"))
		if not from_props.is_empty():
			return from_props
	if registry != null and not registry.server_name.is_empty():
		return registry.server_name
	return "godot"


func _server_version() -> String:
	if properties != null:
		var from_props := String(properties.get("server_version"))
		if not from_props.is_empty():
			return from_props
	if registry != null and not registry.server_version.is_empty():
		return registry.server_version
	return "0.1.0"


func _rpc_result(id: Variant, result: Dictionary) -> Dictionary:
	return {
		"jsonrpc": "2.0",
		"id": id,
		"result": result,
	}


func _rpc_error(id: Variant, code: int, message: String) -> Dictionary:
	return {
		"jsonrpc": "2.0",
		"id": id,
		"error": {"code": code, "message": message},
	}


func _send_error(id: Variant, code: int, message: String) -> void:
	if transport == null:
		return
	transport.send_line(JSON.stringify(_rpc_error(id, code, message)))
