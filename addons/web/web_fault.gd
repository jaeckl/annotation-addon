class_name WebFault
extends RefCounted

## Handler or filter fault. Dispatcher writes JSON unless a @FaultHandler maps it.
var status: int = 500
var error: String = ""
var message: String = ""
var violations: Array = []
var path: String = ""


func _init(code: int = 500, error_name: String = "", text: String = "", request_path: String = "") -> void:
	status = code
	error = error_name if not error_name.is_empty() else JsonSupport.reason(code)
	message = text
	path = request_path


func to_body() -> Dictionary:
	var body := JsonSupport.error_body(status, error, message, path)
	if not violations.is_empty():
		body["violations"] = violations
	return body
