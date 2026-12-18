@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@Lazy
@RestController("/lazy")
class_name WebLazyApi
extends RefCounted


@GetMapping
func ping() -> Dictionary:
	return {"ok": true}
