class_name WebFilter
extends RefCounted

## Return true to continue. Return false after writing the response.
## Lower order runs first. Ties keep registration order.
var order: int = 0


func filter(_exchange: WebExchange) -> bool:
	return true
