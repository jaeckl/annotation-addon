@RestController
@ConditionalOnProperty(key="server/openapi_enabled", having_value="true")
class_name OpenApiController
extends RefCounted

## Serves OpenAPI JSON generated from the MappingRegistry.
@Inject var registry: MappingRegistry
@Inject var generator: OpenApiGenerator
@Inject var properties: WebProperties


@GetMapping(path="/openapi.json", produces="application/json")
func document() -> Dictionary:
	var title := properties.openapi_title if properties != null else "API"
	var version := properties.openapi_version if properties != null else "1.0.0"
	return generator.build(registry, title, version)
