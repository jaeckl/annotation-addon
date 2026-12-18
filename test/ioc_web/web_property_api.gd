@ConditionalOnProperty(key="web/probe", having_value="yes")
@RestController("/probe")
class_name WebPropertyApi
extends RefCounted


@GetMapping
func ping() -> Dictionary:
	return {"probe": true}
