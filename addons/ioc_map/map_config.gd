@Configuration
class_name MapConfig
extends RefCounted

## Publishes a shared ConvertsRegistry (with builtins) and FieldMapper.
## MapHook registers @Converts methods from Configuration/Component hosts.


@Component
func converts_registry() -> ConvertsRegistry:
	return ConvertsRegistry.with_defaults()


@Component
func field_mapper(registry: ConvertsRegistry) -> FieldMapper:
	return FieldMapper.new(registry)
