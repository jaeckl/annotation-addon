class_name BadPathApi
extends RefCounted

## Compiler fixture. Not a REST product.


@GetMapping("players")
func ping() -> Dictionary:
	return {"ok": true}


@GetMapping("/players/{id}")
func one() -> Dictionary:
	return {"ok": true}
