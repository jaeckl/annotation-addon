@Component
class_name McpHook
extends ContainerHook

## Validates a published @McpServer and registers its tools. Starts stdio from
## after_discover when mcp/enabled.
@Inject var registry: McpRegistry
@Inject var properties: McpProperties
@Inject var session: McpSession
var _compiler := McpCompiler.new()


func before_ready(instance: Object) -> void:
	if instance == null:
		return
	var script := instance.get_script() as GDScript
	if script == null:
		return
	if not AnnotationUtils.has_annotation(script, McpServer):
		return
	if registry == null:
		push_error("Mcp: McpRegistry is not published.")
		return
	var registered := _compiler.register_host(registry, script, instance)
	if registered == 0 and properties != null and properties.fail_on_registry_error:
		push_error("Mcp: %s registered no tools." % _label(script))


func after_discover(container: IOCContainer) -> void:
	if container == null:
		return
	if properties != null and not properties.enabled:
		return
	var app := container.resolve(McpApplication) as McpApplication
	if app == null:
		return
	app.start_if_needed()


func _label(script: GDScript) -> String:
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name
