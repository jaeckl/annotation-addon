@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController
class_name PrincipalApi
extends RefCounted


@GetMapping(path="/whoami")
func whoami(principal: WebPrincipal) -> Dictionary:
	if principal == null:
		return {"name": ""}
	return {"name": principal.name}
