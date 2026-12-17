class_name HttpTransport
extends RefCounted

## Port in front of the socket loop. A later engine server can replace TcpHttpTransport.


func listen(_bind: String, _port: int) -> Error:
	return ERR_UNAVAILABLE


func poll() -> void:
	pass


func take_exchange() -> WebExchange:
	return null


func write(_exchange: WebExchange) -> void:
	pass


func close() -> void:
	pass


func local_port() -> int:
	return 0
