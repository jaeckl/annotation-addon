class_name HttpTestResult
extends RefCounted

## Holds one response and asserts status and JSON fields.
var response: WebResponse
var adapter: Object
var exchange: WebExchange


func _init(web_response: WebResponse = null, runner: Object = null) -> void:
	response = web_response
	adapter = runner


func expect_status(code: int) -> HttpTestResult:
	var actual := response.status if response != null else 0
	if actual != code:
		_fail("Expected status %d, got %d. Body: %s" % [code, actual, _body()])
	return self


func expect_json(key: String, value: Variant) -> HttpTestResult:
	var parsed: Variant = _parsed()
	if not (parsed is Dictionary) or not (parsed as Dictionary).has(key) or (parsed as Dictionary)[key] != value:
		_fail("Expected JSON %s=%s. Body: %s" % [key, str(value), _body()])
	return self


func expect_body(text: String) -> HttpTestResult:
	if _body() != text:
		_fail("Expected body %s, got %s" % [text, _body()])
	return self


func json() -> Variant:
	return _parsed()


func _parsed() -> Variant:
	if response == null:
		return null
	return JSON.parse_string(response.body_text())


func _body() -> String:
	if response == null:
		return ""
	return response.body_text()


func _fail(message: String) -> void:
	if adapter != null and adapter.has_method("fail"):
		adapter.call("fail", message)
	else:
		push_error("Web: %s" % message)
