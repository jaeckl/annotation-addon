class_name NodeApi
extends Node

## Compiler fixture. Not a REST product.


@GetMapping("/node")
func ping() -> Dictionary:
	return {"ok": true}
