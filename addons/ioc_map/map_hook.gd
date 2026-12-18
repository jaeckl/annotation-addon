@Component
class_name MapHook
extends ContainerHook

## Registers @Converts methods on published Configuration and Component hosts
## into the shared ConvertsRegistry.

@Inject var registry: ConvertsRegistry


func before_ready(instance: Object) -> void:
	if instance == null or registry == null:
		return
	var script := instance.get_script() as GDScript
	if script == null:
		return
	var is_configuration := AnnotationUtils.has_annotation(script, Configuration)
	var is_component := AnnotationUtils.has_annotation(script, Component)
	if not is_configuration and not is_component:
		return
	var current := script
	while current != null:
		AnnotationUtils.for_each_annotation_initialized(Converts, current, _take.bind({
			"instance": instance,
			"script": current,
			"root": script,
			"configuration": is_configuration,
		}))
		current = current.get_base_script()


func _take(annotation: Object, target: Object, bucket: Dictionary) -> void:
	var mark := annotation as Converts
	if mark == null:
		return
	var root := bucket["root"] as GDScript
	var script := bucket["script"] as GDScript
	if not (target is FunctionInfo):
		push_error("Map: @Converts on %s belongs on a method." % _label(script))
		return
	var info := target as FunctionInfo
	var method_name := StringName(String(info.name))
	if bool(bucket.get("configuration", false)) and AnnotationUtils.has_annotation(root, Component, method_name):
		push_error("Map: %s.%s cannot be @Converts and a @Component factory." % [_label(root), info.name])
		return
	var parameters := ReflectionUtils.get_parameter_list(script, method_name)
	if parameters.size() != 1:
		push_error("Map: %s.%s @Converts must take one parameter." % [_label(root), info.name])
		return
	var parameter := parameters[0] as ParameterInfo
	if parameter == null:
		push_error("Map: %s.%s @Converts parameter is invalid." % [_label(root), info.name])
		return
	var method_info := _method_dictionary(script, method_name)
	var return_info: Dictionary = method_info.get("return", {})
	var target_type := int(return_info.get("type", TYPE_NIL))
	var target_class := String(return_info.get("class_name", ""))
	if target_type == TYPE_NIL and target_class.is_empty():
		push_error("Map: %s.%s @Converts needs a return type." % [_label(root), info.name])
		return
	var instance: Object = bucket["instance"]
	var callable: Callable
	if info.is_static:
		callable = Callable(script, method_name)
	else:
		callable = Callable(instance, method_name)
	var id := String(mark.id).strip_edges()
	var order := int(mark.order)
	registry.register({
		"id": id,
		"order": order,
		"source_type": int(parameter.type),
		"target_type": target_type,
		"target_class": target_class,
		"callable": callable,
		"label": "%s.%s" % [_label(root), info.name],
	})


func _method_dictionary(script: GDScript, method_name: StringName) -> Dictionary:
	if script == null:
		return {}
	for info in script.get_script_method_list():
		if StringName(String(info.get("name", ""))) == method_name:
			return info
	return {}


func _label(script: GDScript) -> String:
	if script == null:
		return "?"
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name
