@Component
class_name WebHook
extends ContainerHook

## Validates a published @RestController and adds its mappings.
## Also registers @FaultHandler methods on any product.

@Inject var registry: MappingRegistry
@Inject var properties: WebProperties
@Inject var dispatcher: Dispatcher
var _compiler := MappingCompiler.new()


func before_ready(instance: Object) -> void:
	if instance == null:
		return
	var script := instance.get_script() as GDScript
	if script == null:
		return
	_register_fault_handlers(script, instance)
	if not AnnotationUtils.has_annotation(script, RestController):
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


func _register_fault_handlers(script: GDScript, instance: Object) -> void:
	if dispatcher == null:
		return
	var current := script
	while current != null:
		var bucket := {"instance": instance}
		AnnotationUtils.for_each_annotation_initialized(FaultHandler, current, _take_fault.bind(bucket))
		current = current.get_base_script()


func _take_fault(_annotation: Object, target: Object, bucket: Dictionary) -> void:
	if not (target is FunctionInfo):
		push_error("Web: @FaultHandler belongs on a method.")
		return
	var info := target as FunctionInfo
	if info.is_static:
		push_error("Web: @FaultHandler cannot be static.")
		return
	dispatcher.add_fault_handler(bucket["instance"], info.name)


func _label(script: GDScript) -> String:
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name
