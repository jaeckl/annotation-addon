class_name Requests
extends RefCounted

## App product the container registers. open/close bracket one HTTP dispatch.
## resolve reads a @RequestScoped product at call time for code that outlives
## the request (controllers stay app-scoped).
var container: IOCContainer


func open(exchange: WebExchange) -> bool:
	if container == null:
		push_error("IOC: request open has no container.")
		return false
	return container.open_request(exchange)


func close() -> void:
	if container == null:
		return
	container.close_request()


func is_open() -> bool:
	return container != null and container.is_request_open()


func current() -> WebExchange:
	if container == null:
		return null
	return container.current_request()


func principal() -> WebPrincipal:
	if container == null:
		return null
	return container.current_principal()


func resolve(type: GDScript, qualifiers: Array = []) -> Object:
	if container == null:
		push_error("IOC: request resolve has no container.")
		return null
	return container.resolve_request(type, qualifiers)
