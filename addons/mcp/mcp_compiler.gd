class_name McpCompiler
extends RefCounted

## Builds tool rows and bind plans from a @McpServer host script.


func register_host(registry: McpRegistry, script: GDScript, instance: Object) -> int:
	if registry == null or script == null:
		push_error("Mcp: register needs a registry and a script.")
		return 0
	var label := _label(script)
	if instance is Node:
		push_error("Mcp: %s is a Node. An MCP server extends RefCounted." % label)
		return 0
	if not _is_refcounted(script):
		push_error("Mcp: %s must extend RefCounted." % label)
		return 0
	if _illegal_combo(script, label):
		return 0
	var class_mark: Variant = AnnotationUtils.get_annotation_initialized(script, McpServer)
	if not (class_mark is McpServer):
		push_error("Mcp: %s needs a class-level @McpServer." % label)
		return 0
	var server_mark := class_mark as McpServer
	if registry.server_name.is_empty():
		var server_name := server_mark.name.strip_edges()
		registry.server_name = label if server_name.is_empty() else server_name
		registry.server_version = server_mark.version.strip_edges()
		if registry.server_version.is_empty():
			registry.server_version = "0.1.0"
		registry.server_description = server_mark.description
	var registered := 0
	var methods := _methods(script)
	for raw_name in methods:
		var method_name := StringName(String(raw_name))
		if not AnnotationUtils.has_annotation(script, McpTool, method_name):
			continue
		var info: Dictionary = methods[raw_name]
		if bool(info.get("static", false)):
			push_error("Mcp: %s.%s is static and cannot be a tool." % [label, method_name])
			continue
		if _lifecycle(script, method_name):
			push_error("Mcp: %s.%s is a lifecycle method and cannot be a tool." % [label, method_name])
			continue
		if _awaits(script, method_name):
			push_error("Mcp: %s.%s cannot await." % [label, method_name])
			continue
		var tool_mark: Variant = AnnotationUtils.get_annotation_initialized(script, McpTool, method_name)
		if not (tool_mark is McpTool):
			continue
		var mark := tool_mark as McpTool
		var tool_name := mark.name.strip_edges()
		if tool_name.is_empty():
			tool_name = String(method_name)
		var plan := build_plan(script, method_name, label)
		if plan == null:
			continue
		if not _return_ok(plan, label, method_name):
			continue
		var schema := build_schema(plan)
		var row := McpToolRow.new()
		row.name = tool_name
		row.description = mark.description
		row.title = mark.title
		row.input_schema = schema
		row.bind_plan = plan
		row.label = "%s.%s" % [label, method_name]
		row.host = instance
		row.method = method_name
		if instance != null:
			row.callable = Callable(instance, method_name)
		if not registry.add(row):
			continue
		registered += 1
	return registered


func build_plan(script: GDScript, method_name: StringName, label: String = "") -> McpBindPlan:
	if label.is_empty():
		label = _label(script)
	var parameters := ReflectionUtils.get_parameter_list(script, method_name)
	var plan := McpBindPlan.new()
	plan.param_count = parameters.size()
	var info := _method_info(script, method_name)
	plan.return_type = int(info.get("return_type", TYPE_NIL))
	plan.return_class = String(info.get("return_class", ""))
	plan.return_void = plan.return_type == TYPE_NIL and plan.return_class.is_empty()
	for i in parameters.size():
		var parameter := parameters[i] as ParameterInfo
		if parameter == null:
			push_error("Mcp: %s.%s has an invalid parameter." % [label, method_name])
			return null
		var pname := String(parameter.name)
		var type_code := int(parameter.type)
		var type_class := String(parameter.type_class)
		var param_mark: Variant = AnnotationUtils.get_annotation_initialized(script, McpParam, method_name, parameter.name)
		if type_class == "McpExchange":
			if param_mark != null:
				push_error("Mcp: %s.%s McpExchange cannot carry @McpParam." % [label, method_name])
				return null
			if plan.exchange_param_index != -1:
				push_error("Mcp: %s.%s has more than one McpExchange." % [label, method_name])
				return null
			plan.exchange_param_index = i
			continue
		if not McpSchema.supported(type_code, type_class):
			push_error("Mcp: %s.%s parameter %s has unsupported type." % [label, method_name, pname])
			return null
		var schema_name := pname
		var description := ""
		var has_default := _has_param_default(script, method_name, i)
		var required := not has_default
		if param_mark is McpParam:
			var mark := param_mark as McpParam
			var override_name := mark.name.strip_edges()
			if not override_name.is_empty():
				schema_name = override_name
			description = mark.description
			# Annotation default required=true cannot mean "force required" when
			# the GDScript param already has a default. Only required=false
			# is an explicit override (make optional).
			if not mark.required:
				required = false
		var slot := {
			"name": schema_name,
			"param_name": pname,
			"param_index": i,
			"type": type_code,
			"type_class": type_class,
			"description": description,
			"required": required,
			"has_default": has_default,
			"default": _method_param_default(script, method_name, i),
		}
		plan.slots.append(slot)
	return plan


func build_schema(plan: McpBindPlan) -> Dictionary:
	var properties := {}
	var required: Array = []
	for item in plan.slots:
		var slot: Dictionary = item
		var prop_name := String(slot.get("name", ""))
		var fragment := McpSchema.type_schema(int(slot.get("type", TYPE_NIL)), String(slot.get("type_class", "")))
		if fragment.is_empty():
			continue
		var description := String(slot.get("description", ""))
		if not description.is_empty():
			fragment["description"] = description
		properties[prop_name] = fragment
		if bool(slot.get("required", true)):
			required.append(prop_name)
	return McpSchema.object_schema(properties, required)


func _return_ok(plan: McpBindPlan, label: String, method_name: StringName) -> bool:
	if plan.return_void:
		return true
	match plan.return_type:
		TYPE_NIL, TYPE_STRING, TYPE_STRING_NAME, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_DICTIONARY, TYPE_ARRAY:
			return true
		TYPE_OBJECT:
			push_error("Mcp: %s.%s cannot return Object in v1." % [label, method_name])
			return false
		_:
			push_error("Mcp: %s.%s has an unsupported return type." % [label, method_name])
			return false


func _illegal_combo(script: GDScript, label: String) -> bool:
	for mark_name in ["View", "Model", "Controller", "RestController", "Command", "Pooled", "Aspect", "Scene"]:
		var mark := _global(mark_name)
		if mark != null and AnnotationUtils.has_annotation(script, mark):
			push_error("Mcp: %s cannot combine @McpServer with @%s." % [label, mark_name])
			return true
	return false


func _methods(script: GDScript) -> Dictionary:
	var found := {}
	var current := script
	while current != null:
		for item in current.get_script_method_list():
			var info: Dictionary = item
			var method_name := String(info.get("name", ""))
			if method_name.is_empty() or found.has(method_name):
				continue
			var flags := int(info.get("flags", 0))
			var returned: Dictionary = info.get("return", {})
			found[method_name] = {
				"static": (flags & METHOD_FLAG_STATIC) != 0,
				"return_type": int(returned.get("type", TYPE_NIL)),
				"return_class": String(returned.get("class_name", "")),
			}
		current = current.get_base_script()
	return found


func _method_info(script: GDScript, method_name: StringName) -> Dictionary:
	return _methods(script).get(String(method_name), {})


func _lifecycle(script: GDScript, method_name: StringName) -> bool:
	for mark_name in ["Ready", "OnDestroy", "Process", "PhysicsProcess"]:
		var mark := _global(mark_name)
		if mark != null and AnnotationUtils.has_annotation(script, mark, method_name):
			return true
	return false


func _awaits(script: GDScript, method_name: StringName) -> bool:
	var source := script.source_code
	if source.is_empty():
		return false
	var needle := "func %s" % method_name
	var start := source.find(needle)
	if start == -1:
		return false
	var next := source.find("\nfunc ", start + needle.length())
	var body := source.substr(start) if next == -1 else source.substr(start, next - start)
	return body.find("await ") != -1


func _has_param_default(script: GDScript, method_name: StringName, param_index: int) -> bool:
	return not _method_param_default_missing(script, method_name, param_index)


func _method_param_default_missing(script: GDScript, method_name: StringName, param_index: int) -> bool:
	if script == null or param_index < 0:
		return true
	var current := script
	while current != null:
		for item in current.get_script_method_list():
			var info: Dictionary = item
			if String(info.get("name", "")) != String(method_name):
				continue
			var args: Array = info.get("args", [])
			var defaults: Array = info.get("default_args", [])
			if defaults.is_empty():
				return true
			var first_default := args.size() - defaults.size()
			return param_index < first_default
		current = current.get_base_script()
	return true


func _method_param_default(script: GDScript, method_name: StringName, param_index: int) -> Variant:
	if script == null or param_index < 0:
		return null
	var current := script
	while current != null:
		for item in current.get_script_method_list():
			var info: Dictionary = item
			if String(info.get("name", "")) != String(method_name):
				continue
			var args: Array = info.get("args", [])
			var defaults: Array = info.get("default_args", [])
			if defaults.is_empty():
				return null
			var first_default := args.size() - defaults.size()
			if param_index < first_default:
				return null
			return defaults[param_index - first_default]
		current = current.get_base_script()
	return null


func _is_refcounted(script: GDScript) -> bool:
	var base := script.get_instance_base_type()
	return base == &"RefCounted" or ClassDB.is_parent_class(base, &"RefCounted")


func _label(script: GDScript) -> String:
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name


func _global(mark_name: String) -> GDScript:
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == mark_name:
			var path := String(entry.get("path", ""))
			if path.is_empty():
				return null
			return load(path) as GDScript
	return null
