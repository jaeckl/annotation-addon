@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController("/fault")
class_name FaultApi
extends RefCounted


@GetMapping("/boom")
func boom() -> WebFault:
	return WebFault.new(422, "Unprocessable Entity", "bad player", "/fault/boom")


@GetMapping("/who")
func who(exchange: WebExchange) -> Dictionary:
	var principal := exchange.attribute("principal") as WebPrincipal
	if principal == null:
		return {"name": ""}
	return {"name": principal.name, "roles": principal.roles}
