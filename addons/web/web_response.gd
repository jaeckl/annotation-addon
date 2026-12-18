class_name WebResponse
extends RefCounted

## One HTTP response. Helpers replace status, headers, and body.
var status: int = 200
var headers: Dictionary = {}
var body: PackedByteArray = PackedByteArray()


func json(value: Variant, code: int = 200) -> void:
	status = code
	headers["content-type"] = "application/json"
	body = JSON.stringify(value).to_utf8_buffer()


func text(value: String, code: int = 200) -> void:
	status = code
	headers["content-type"] = "text/plain; charset=utf-8"
	body = value.to_utf8_buffer()


func html(value: String, code: int = 200) -> void:
	status = code
	headers["content-type"] = "text/html; charset=utf-8"
	body = value.to_utf8_buffer()


func empty(code: int = 204) -> void:
	status = code
	body = PackedByteArray()


func header(name: String, value: String) -> void:
	headers[name.strip_edges().to_lower()] = value


func get_header(name: String) -> String:
	return String(headers.get(name.strip_edges().to_lower(), ""))


func body_text() -> String:
	return body.get_string_from_utf8()
