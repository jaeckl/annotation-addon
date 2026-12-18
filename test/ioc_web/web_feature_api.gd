@ConditionalOnFeature(feature="web_slice_probe")
@RestController("/feature")
class_name WebFeatureApi
extends RefCounted


@GetMapping
func ping() -> Dictionary:
	return {"feature": true}
