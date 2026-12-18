@Component
class_name WebHook
extends ContainerHook

## Validates a published @RestController and adds its mappings.

@Inject var registry: MappingRegistry
@Inject var properties: WebProperties
var _compiler := MappingCompiler.new()


func before_ready(instance: Object) -> void:
	if instance == null:
		return
	var script := instance.get_script() as GDScript
	if script == null or not AnnotationUtils.has_annotation(script, RestController):
		return
	if registry == null:
		push_error("Web: MappingRegistry is not published.")
		return
	var rows := _compiler.compile(script, instance)
	var registered := 0
	for row in rows:
		if registry.add(row):
			registered += 1
	if registered == 0 and properties != null and properties.fail_on_mapping_error:
		push_error("Web: %s registered no mappings." % _label(script))


func _label(script: GDScript) -> String:
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name
