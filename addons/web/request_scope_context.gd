class_name RequestScopeContext
extends RefCounted

## Main-thread holder for the active WebExchange. IoC Requests and the
## dispatcher open/close this around one handle() call.
static var _exchange: WebExchange = null


static func open(exchange: WebExchange) -> void:
	_exchange = exchange


static func close() -> void:
	_exchange = null


static func current() -> WebExchange:
	return _exchange


static func principal() -> WebPrincipal:
	if _exchange == null:
		return null
	var value: Variant = _exchange.attribute("principal")
	if value is WebPrincipal:
		return value as WebPrincipal
	return null


static func is_open() -> bool:
	return _exchange != null
