class_name InProcessHttpTransport
extends HttpTransport

## Never binds a port. A test can hand it a request and read the exchange.
var dispatcher: Dispatcher
var last_exchange: WebExchange


func _init(request_dispatcher: Dispatcher = null) -> void:
	dispatcher = request_dispatcher


func listen(_bind: String, _port: int) -> Error:
	return OK


func handle(request: WebRequest) -> WebResponse:
	var exchange := WebExchange.new()
	exchange.request = request
	last_exchange = exchange
	if dispatcher != null:
		dispatcher.dispatch(exchange)
	return exchange.response


func close() -> void:
	last_exchange = null
