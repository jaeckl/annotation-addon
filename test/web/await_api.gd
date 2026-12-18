class_name AwaitApi
extends RefCounted

## Compiler fixture. Not a REST product.


@GetMapping("/later")
func ping() -> Dictionary:
	await Engine.get_main_loop().process_frame
	return {"ok": true}
