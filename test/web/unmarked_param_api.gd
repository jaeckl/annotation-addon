class_name UnmarkedParamApi
extends RefCounted

## Compiler fixture. Not a REST product.


@GetMapping("/plain")
func ping(id: String) -> Dictionary:
	return {"id": id}
