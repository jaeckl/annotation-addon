class_name WebProperties
extends RefCounted

## server/* settings. Phase 1 reads ProjectSettings and the process environment.
var enabled: bool = false
var address: String = "127.0.0.1"
var port: int = 8080
var max_body_bytes: int = 1048576
var max_header_bytes: int = 16384
var idle_timeout_ms: int = 10000
var error_detail: bool = false
var fail_on_mapping_error: bool = false


func load_defaults() -> void:
	enabled = _flag("server/enabled", "SERVER_ENABLED", false)
	address = _text("server/address", "SERVER_ADDRESS", "127.0.0.1")
	port = _number("server/port", "SERVER_PORT", 8080)
	max_body_bytes = _number("server/max_body_bytes", "SERVER_MAX_BODY_BYTES", 1048576)
	max_header_bytes = _number("server/max_header_bytes", "SERVER_MAX_HEADER_BYTES", 16384)
	idle_timeout_ms = _number("server/idle_timeout_ms", "SERVER_IDLE_TIMEOUT_MS", 10000)
	error_detail = _flag("server/error_detail", "SERVER_ERROR_DETAIL", false)
	fail_on_mapping_error = _flag("server/fail_on_mapping_error", "SERVER_FAIL_ON_MAPPING_ERROR", false)


func _flag(key: String, env_name: String, fallback: bool) -> bool:
	var text := _raw(key, env_name)
	if text.is_empty():
		return fallback
	return text.strip_edges().to_lower() == "true"


func _text(key: String, env_name: String, fallback: String) -> String:
	var text := _raw(key, env_name)
	if text.is_empty():
		return fallback
	return text


func _number(key: String, env_name: String, fallback: int) -> int:
	var text := _raw(key, env_name)
	if text.is_empty() or not text.is_valid_int():
		return fallback
	return text.to_int()


func _raw(key: String, env_name: String) -> String:
	if ProjectSettings.has_setting(key):
		return str(ProjectSettings.get_setting(key))
	if OS.has_environment(env_name):
		return OS.get_environment(env_name)
	return ""
