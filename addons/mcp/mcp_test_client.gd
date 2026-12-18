class_name McpTestClient
extends RefCounted

## In-process MCP client. Talks to McpSession without stdio.
var session: McpSession
var adapter: Object = null
var _next_id := 1
var _last: Dictionary = {}


func _init(mcp_session: McpSession = null, runner: Object = null) -> void:
	session = mcp_session
	adapter = runner


func initialize() -> McpTestClient:
	_last = _request("initialize", {
		"protocolVersion": McpSession.PROTOCOL_VERSION,
		"capabilities": {},
		"clientInfo": {"name": "mcp-test-client", "version": "0.1.0"},
	})
	_notify("notifications/initialized")
	return self


func list_tools() -> McpTestClient:
	_last = _request("tools/list", {})
	return self


func call_tool(tool_name: String, arguments: Dictionary = {}) -> McpTestClient:
	_last = _request("tools/call", {"name": tool_name, "arguments": arguments})
	return self


func exchange() -> Dictionary:
	return _last


func result() -> Dictionary:
	if typeof(_last.get("result")) == TYPE_DICTIONARY:
		return _last.get("result")
	return {}


func expect_ok() -> McpTestClient:
	var ok := not _last.has("error")
	if adapter != null and adapter.has_method("assert_true"):
		adapter.assert_true(ok, "Mcp: expected OK, got error %s" % _last.get("error"))
	return self


func expect_tool_ok() -> McpTestClient:
	expect_ok()
	var body := result()
	var ok := not bool(body.get("isError", false))
	if adapter != null and adapter.has_method("assert_true"):
		adapter.assert_true(ok, "Mcp: tool returned isError")
	return self


func expect_tool_error_contains(fragment: String) -> McpTestClient:
	expect_ok()
	var body := result()
	var is_err := bool(body.get("isError", false))
	if adapter != null and adapter.has_method("assert_true"):
		adapter.assert_true(is_err, "Mcp: expected tool isError")
	var text := _content_text(body)
	if adapter != null and adapter.has_method("assert_true"):
		adapter.assert_true(text.find(fragment) != -1, "Mcp: expected '%s' in '%s'" % [fragment, text])
	return self


func tools() -> Array:
	var body := result()
	if typeof(body.get("tools")) == TYPE_ARRAY:
		return body.get("tools")
	return []


func content_text() -> String:
	return _content_text(result())


func content_blocks() -> Array:
	var body := result()
	var content = body.get("content", [])
	if typeof(content) != TYPE_ARRAY:
		return []
	return content


func content_image() -> Dictionary:
	## First image content block, or {}.
	for item in content_blocks():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var block: Dictionary = item
		if String(block.get("type", "")) == "image":
			return block
	return {}


func _request(method: String, params: Dictionary) -> Dictionary:
	var id := _next_id
	_next_id += 1
	var message := {
		"jsonrpc": "2.0",
		"id": id,
		"method": method,
		"params": params,
	}
	return session.handle_message(message)


func _notify(method: String, params: Dictionary = {}) -> void:
	session.handle_message({
		"jsonrpc": "2.0",
		"method": method,
		"params": params,
	})


func _content_text(body: Dictionary) -> String:
	var content = body.get("content", [])
	if typeof(content) != TYPE_ARRAY or content.is_empty():
		return ""
	## Prefer the first text block (image+text results put text second).
	for item in content:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var block: Dictionary = item
		if String(block.get("type", "")) == "text":
			return String(block.get("text", ""))
	var first = content[0]
	if typeof(first) != TYPE_DICTIONARY:
		return ""
	return String(first.get("text", ""))
