@Configuration
@ConfigurationPropertiesScan(root="res://addons/ioc_cli")
class_name CliConfig
extends RefCounted

## Publishes the command registry and argv runner.


@Component
func command_registry() -> CommandRegistry:
	return CommandRegistry.new()


@ConditionalOnMissingComponent(type_name="FieldMapper")
@Component
func cli_field_mapper() -> FieldMapper:
	return FieldMapper.new()


@Eager
@Component
func cli_application(registry: CommandRegistry, properties: CliProperties, mapper: FieldMapper) -> CliApplication:
	var app := CliApplication.new()
	app.registry = registry
	app.properties = properties
	app.mapper = mapper
	return app
