class_name LocalhostOnlyFilter
extends WebFilter

## 403 unless the remote address is loopback.


func _init() -> void:
	order = 50


func filter(exchange: WebExchange) -> bool:
	if exchange == null or exchange.request == null:
		return true
	var address := exchange.request.remote_address.strip_edges()
	if _is_loopback(address):
		return true
	var path := exchange.request.path
	exchange.response.json(JsonSupport.error_body(403, "Forbidden", "Loopback only.", path), 403)
	exchange.aborted = true
	return false


func _is_loopback(address: String) -> bool:
	if address.is_empty() or address == "127.0.0.1" or address == "::1" or address == "localhost":
		return true
	if address.begins_with(":ffff:127."):
		return true
	return false
