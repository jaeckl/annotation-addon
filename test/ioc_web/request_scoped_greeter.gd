@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@Component
@RequestScoped
class_name RequestScopedGreeter
extends RefCounted

@Inject var principal: WebPrincipal


func greet() -> String:
	if principal == null:
		return "anon"
	return "hi %s" % principal.name
