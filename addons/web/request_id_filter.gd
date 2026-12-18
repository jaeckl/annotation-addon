class_name RequestIdFilter
extends WebFilter

## Copies or creates X-Request-Id on every exchange.
var header_name: String = "x-request-id"


func _init() -> void:
	order = -100


func filter(exchange: WebExchange) -> bool:
	if exchange == null or exchange.request == null:
		return true
	var existing := exchange.request.header(header_name)
	if existing.is_empty():
		existing = _new_id()
		exchange.request.headers[header_name] = existing
	exchange.set_attribute("request_id", existing)
	if exchange.response != null:
		exchange.response.header(header_name, existing)
	return true


func _new_id() -> String:
	return "%d-%d" % [Time.get_ticks_usec(), randi()]
