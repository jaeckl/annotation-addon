@Component
class_name CliHook
extends ContainerHook

## Validates a published @Command host and registers its leaves. Runs the
## argv frontend from after_discover once eager products exist.
@Inject var registry: CommandRegistry
@Inject var properties: CliProperties
var _compiler := CommandCompiler.new()


func before_ready(instance: Object) -> void:
	if instance == null:
		return
	var script := instance.get_script() as GDScript
	if script == null:
		return
	if not AnnotationUtils.has_annotation(script, Command):
		return
	if registry == null:
		push_error("Cli: CommandRegistry is not published.")
		return
	var registered := _compiler.register_host(registry, script, instance)
	if registered == 0 and properties != null and properties.fail_on_registry_error:
		push_error("Cli: %s registered no commands." % _label(script))


func after_discover(container: IOCContainer) -> void:
	if container == null:
		return
	var app := container.resolve(CliApplication) as CliApplication
	if app == null:
		return
	app.run_if_needed(container)


func _label(script: GDScript) -> String:
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name
