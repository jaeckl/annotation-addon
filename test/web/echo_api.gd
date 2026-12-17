@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController("/echo")
class_name EchoApi
extends RefCounted

## Hand-built router fixture. Not a container product by itself.


@GetMapping("/{id}")
func one(@PathVariable id: String) -> Dictionary:
	return {"id": id}


@GetMapping
func list(@RequestParam(required=false, default_value="2") limit: int) -> Array:
	return [limit]


@PostMapping
func create(@RequestBody body: Dictionary) -> Dictionary:
	return body


@GetMapping("/missing")
func missing() -> Variant:
	return null


@GetMapping("/void")
func nothing() -> void:
	pass


@GetMapping("/header")
func header_echo(@RequestHeader(name="X-Token") token: String) -> Dictionary:
	return {"token": token}


@GetMapping("/created")
@ResponseStatus(201)
func created() -> Dictionary:
	return {"ok": true}
