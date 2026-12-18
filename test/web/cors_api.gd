@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@CrossOrigin(origins=["https://app.example"])
@RestController("/cors")
class_name CorsApi
extends RefCounted


@GetMapping("/ping")
func ping() -> Dictionary:
	return {"ok": true}


@PostMapping("/ping")
func create(@RequestBody body: Dictionary) -> Dictionary:
	return body
