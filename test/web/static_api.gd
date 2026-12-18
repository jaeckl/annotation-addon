class_name StaticApi
extends RefCounted

## Compiler fixture. Not a REST product.


@GetMapping("/static")
static func ping() -> Dictionary:
	return {"ok": true}
