class_name CommandCompiler
extends RefCounted

## Builds command groups/leaves and bind plans from a @Command host script.


func register_host(registry: CommandRegistry, script: GDScript, instance: Object) -> int:
	if registry == null or script == null:
		push_error("Cli: register needs a registry and a script.")
		return 0
	var label := _label(script)
	if AnnotationUtils.has_annotation(script, CliIgnore):
		return 0
	if instance is Node:
		push_error("Cli: %s is a Node. A command host extends RefCounted." % label)
		return 0
	if not _is_refcounted(script):
		push_error("Cli: %s must extend RefCounted." % label)
		return 0
	if _illegal_combo(script, label):
		return 0
	var class_mark: Variant = AnnotationUtils.get_annotation_initialized(script, Command)
	if not (class_mark is Command):
		push_error("Cli: %s needs a class-level @Command." % label)
		return 0
	var group_mark := class_mark as Command
	var group_name := group_mark.name.strip_edges()
	if group_name.is_empty():
		group_name = CliNames.kebab_case(label)
	var group_path := CliNames.split_path(group_name)
	if group_path.is_empty():
		push_error("Cli: %s has an empty command name." % label)
		return 0
	var group := registry.add_group(group_path, group_mark.description, group_mark.hidden)
	if group == null:
		return 0
	var help_mark: Variant = AnnotationUtils.get_annotation_initialized(script, CliHelp)
	if help_mark is CliHelp:
		group.epilog = String((help_mark as CliHelp).epilog)
	var registered := 0
	var methods := _methods(script)
	for raw_name in methods:
		var method_name := StringName(String(raw_name))
		if AnnotationUtils.has_annotation(script, CliIgnore, method_name):
			continue
		if not AnnotationUtils.has_annotation(script, Command, method_name):
			continue
		var info: Dictionary = methods[raw_name]
		if bool(info.get("static", false)):
			push_error("Cli: %s.%s is static and cannot be a command." % [label, method_name])
			continue
		if _lifecycle(script, method_name):
			push_error("Cli: %s.%s is a lifecycle method and cannot be a command." % [label, method_name])
			continue
		if _awaits(script, method_name):
			push_error("Cli: %s.%s cannot await." % [label, method_name])
			continue
		var method_mark: Variant = AnnotationUtils.get_annotation_initialized(script, Command, method_name)
		if not (method_mark is Command):
			continue
		var leaf_mark := method_mark as Command
		var leaf_name := leaf_mark.name.strip_edges()
		if leaf_name.is_empty():
			leaf_name = CliNames.kebab_case(String(method_name))
		var leaf_segments := CliNames.split_path(leaf_name)
		if leaf_segments.is_empty():
			push_error("Cli: %s.%s has an empty command name." % [label, method_name])
			continue
		var plan := build_plan(script, method_name, label)
		if plan == null:
			continue
		if not _return_ok(plan, label, method_name):
			continue
		var leaf_path := group_path.duplicate()
		for segment in leaf_segments:
			leaf_path.append(String(segment))
		var callable := Callable()
		if instance != null:
			callable = Callable(instance, method_name)
		var leaf := registry.add_leaf(
			leaf_path,
			callable,
			plan,
			leaf_mark.description,
			leaf_mark.usage,
			leaf_mark.hidden,
			"%s.%s" % [label, method_name],
		)
		if leaf == null:
			continue
		leaf.host = instance
		leaf.method = method_name
		var method_help: Variant = AnnotationUtils.get_annotation_initialized(script, CliHelp, method_name)
		if method_help is CliHelp:
			leaf.epilog = String((method_help as CliHelp).epilog)
		registered += 1
	return registered


func build_plan(script: GDScript, method_name: StringName, label: String = "") -> BindPlan:
	if label.is_empty():
		label = _label(script)
	var parameters := ReflectionUtils.get_parameter_list(script, method_name)
	var style_a := false
	var style_b := false
	var dto_script: GDScript = null
	var dto_index := -1
	var context_index := -1
	var param_slots: Array = []
	for i in parameters.size():
		var parameter := parameters[i] as ParameterInfo
		if parameter == null:
			push_error("Cli: %s.%s has an invalid parameter." % [label, method_name])
			return null
		var pname := String(parameter.name)
		var type_class := String(parameter.type_class)
		var option_mark: Variant = AnnotationUtils.get_annotation_initialized(script, Option, method_name, parameter.name)
		var argument_mark: Variant = AnnotationUtils.get_annotation_initialized(script, Argument, method_name, parameter.name)
		if option_mark != null and argument_mark != null:
			push_error("Cli: %s.%s parameter %s has @Option and @Argument." % [label, method_name, pname])
			return null
		if type_class == "CliContext":
			if option_mark != null or argument_mark != null:
				push_error("Cli: %s.%s CliContext cannot carry bind marks." % [label, method_name])
				return null
			if context_index != -1:
				push_error("Cli: %s.%s has more than one CliContext." % [label, method_name])
				return null
			context_index = i
			continue
		if option_mark is Option or argument_mark is Argument:
			style_a = true
			var slot := _param_slot(option_mark, argument_mark, parameter, i, script, method_name)
			if slot.is_empty():
				push_error("Cli: %s.%s parameter %s is invalid." % [label, method_name, pname])
				return null
			param_slots.append(slot)
			continue
		var candidate := _dto_script(type_class)
		if candidate != null and _is_style_b_dto(candidate):
			if dto_index != -1:
				push_error("Cli: %s.%s has more than one DTO parameter." % [label, method_name])
				return null
			if _dto_illegal(candidate, label, method_name):
				return null
			style_b = true
			dto_script = candidate
			dto_index = i
			continue
		push_error("Cli: %s.%s parameter %s has no bind mark." % [label, method_name, pname])
		return null
	if style_a and style_b:
		push_error("Cli: %s.%s cannot mix Style A and Style B." % [label, method_name])
		return null
	var plan := BindPlan.new()
	plan.param_count = parameters.size()
	plan.context_param_index = context_index
	plan.return_void = _returns_void(script, method_name)
	var method_info := _method_info(script, method_name)
	plan.return_type = int(method_info.get("return_type", TYPE_NIL))
	plan.return_class = String(method_info.get("return_class", ""))
	if style_b:
		plan.style = BindPlan.STYLE_B
		plan.dto_script = dto_script
		plan.dto_param_index = dto_index
		var field_slots := _dto_slots(dto_script, label, method_name)
		if field_slots == null:
			return null
		plan.slots = field_slots
	else:
		plan.style = BindPlan.STYLE_A
		plan.slots = param_slots
	if not _slots_ok(plan.slots, label, method_name):
		return null
	return plan


func _option_names(mark: Option, fallback_key: String) -> PackedStringArray:
	var names := PackedStringArray()
	for item in mark.names:
		names.append(String(item))
	if names.is_empty():
		return CliNames.default_option_names(fallback_key)
	return names


func _param_slot(option_mark: Variant, argument_mark: Variant, parameter: ParameterInfo, index: int, host_script: GDScript, method_name: StringName) -> Dictionary:
	var pname := String(parameter.name)
	var type_code := int(parameter.type)
	var type_class := String(parameter.type_class)
	if option_mark is Option:
		var mark := option_mark as Option
		var names := _option_names(mark, pname)
		var default_text := _resolve_param_default(mark.default_value, host_script, method_name, index)
		var shaped := _shape_arity(mark.arity, type_code, default_text, mark.required, true)
		if shaped.is_empty():
			return {}
		shaped["kind"] = "option"
		shaped["key"] = "p:%s" % pname
		shaped["name"] = pname
		shaped["names"] = names
		shaped["description"] = mark.description
		shaped["default"] = default_text
		shaped["hidden"] = mark.hidden
		shaped["type"] = type_code
		shaped["type_class"] = type_class
		shaped["param_index"] = index
		shaped["field"] = ""
		shaped["host_script"] = host_script
		shaped["method"] = String(method_name)
		shaped["param_name"] = pname
		return shaped
	if argument_mark is Argument:
		var mark := argument_mark as Argument
		var arg_name := mark.name.strip_edges()
		if arg_name.is_empty():
			arg_name = pname
		var default_text := _resolve_param_default(mark.default_value, host_script, method_name, index)
		var shaped := _shape_arity(mark.arity, type_code, default_text, mark.required, false)
		if shaped.is_empty():
			return {}
		shaped["kind"] = "argument"
		shaped["key"] = "p:%s" % pname
		shaped["name"] = arg_name
		shaped["names"] = PackedStringArray()
		shaped["description"] = mark.description
		shaped["default"] = default_text
		shaped["hidden"] = false
		shaped["type"] = type_code
		shaped["type_class"] = type_class
		shaped["param_index"] = index
		shaped["field"] = ""
		shaped["host_script"] = host_script
		shaped["method"] = String(method_name)
		shaped["param_name"] = pname
		return shaped
	return {}


func _dto_slots(dto_script: GDScript, label: String, method_name: StringName) -> Variant:
	var slots: Array = []
	var seen_fields := {}
	var current := dto_script
	var ordered: Array = []
	while current != null:
		for item in ReflectionUtils.get_variable_list(current):
			var info := item as VariableInfo
			if info == null or info.is_static:
				continue
			var field := String(info.name)
			if field.is_empty() or seen_fields.has(field):
				continue
			seen_fields[field] = true
			ordered.append({"script": current, "info": info})
		current = current.get_base_script()
	# Declaration order: walk again from most-derived first as ReflectionUtils lists.
	# Rebuild in source order by scanning most-derived script variables only once above
	# (derived first, skip duplicates from bases) — reverse so base fields come first? 
	# Design: field order follows script variable declaration order on the DTO class.
	ordered.clear()
	seen_fields.clear()
	current = dto_script
	var stack: Array = []
	while current != null:
		stack.append(current)
		current = current.get_base_script()
	stack.reverse()
	for script_item in stack:
		var owned := script_item as GDScript
		for item in ReflectionUtils.get_variable_list(owned):
			var info := item as VariableInfo
			if info == null or info.is_static:
				continue
			var field := String(info.name)
			if field.is_empty() or seen_fields.has(field):
				continue
			seen_fields[field] = true
			var member := StringName(field)
			var option_mark: Variant = AnnotationUtils.get_annotation_initialized(dto_script, Option, member)
			var argument_mark: Variant = AnnotationUtils.get_annotation_initialized(dto_script, Argument, member)
			if option_mark == null and argument_mark == null:
				continue
			if option_mark != null and argument_mark != null:
				push_error("Cli: %s.%s DTO field %s has @Option and @Argument." % [label, method_name, field])
				return null
			var type_code := int(info.type)
			var type_class := String(info.type_class)
			if option_mark is Option:
				var mark := option_mark as Option
				var names := _option_names(mark, field)
				var shaped := _shape_arity(mark.arity, type_code, mark.default_value, mark.required, true)
				if shaped.is_empty():
					return null
				shaped["kind"] = "option"
				shaped["key"] = "f:%s" % field
				shaped["name"] = field
				shaped["names"] = names
				shaped["description"] = mark.description
				shaped["default"] = mark.default_value
				shaped["hidden"] = mark.hidden
				shaped["type"] = type_code
				shaped["type_class"] = type_class
				shaped["param_index"] = -1
				shaped["field"] = field
				shaped["host_script"] = dto_script
				shaped["method"] = ""
				shaped["param_name"] = ""
				slots.append(shaped)
			elif argument_mark is Argument:
				var mark := argument_mark as Argument
				var arg_name := mark.name.strip_edges()
				if arg_name.is_empty():
					arg_name = field
				var shaped := _shape_arity(mark.arity, type_code, mark.default_value, mark.required, false)
				if shaped.is_empty():
					return null
				shaped["kind"] = "argument"
				shaped["key"] = "f:%s" % field
				shaped["name"] = arg_name
				shaped["names"] = PackedStringArray()
				shaped["description"] = mark.description
				shaped["default"] = mark.default_value
				shaped["hidden"] = false
				shaped["type"] = type_code
				shaped["type_class"] = type_class
				shaped["param_index"] = -1
				shaped["field"] = field
				shaped["host_script"] = dto_script
				shaped["method"] = ""
				shaped["param_name"] = ""
				slots.append(shaped)
	if slots.is_empty():
		push_error("Cli: %s.%s DTO has no @Option/@Argument fields." % [label, method_name])
		return null
	return slots


func _shape_arity(raw_arity: String, type_code: int, default_value: String, required: bool, is_option: bool) -> Dictionary:
	var arity := raw_arity.strip_edges()
	if arity.is_empty():
		arity = "1"
	# Bool options default to flags when arity is left at "1".
	# A filled GDScript/annotation default (e.g. false → "false") must not
	# keep the slot value-taking; flags still omit-ok via arity "0".
	if is_option and arity == "1" and type_code == TYPE_BOOL:
		arity = "0"
	var parsed := CliArity.parse(arity)
	if not bool(parsed.get("ok", false)):
		push_error(String(parsed.get("message", "Cli: bad arity.")))
		return {}
	var min_count := int(parsed.get("min", 1))
	var max_count := int(parsed.get("max", 1))
	var is_flag := bool(parsed.get("flag", false))
	var multi := bool(parsed.get("multi", false))
	var effectively_required := required
	if min_count == 0:
		effectively_required = false
	elif not is_option and min_count >= 1:
		effectively_required = true
	# Optional options with a default: presence is not required even when arity is "1".
	if is_option and not required and not default_value.is_empty() and not multi and not is_flag:
		effectively_required = false
		if min_count > 0:
			min_count = 0
	return {
		"arity": arity,
		"arity_min": min_count,
		"arity_max": max_count,
		"flag": is_flag,
		"multi": multi,
		"required": effectively_required,
	}


## Annotation default_value wins; otherwise the GDScript parameter default literal.
func _resolve_param_default(annotation_default: String, script: GDScript, method_name: StringName, param_index: int) -> String:
	var marked := annotation_default.strip_edges()
	if not marked.is_empty():
		return marked
	return _method_param_default_literal(script, method_name, param_index)


func _method_param_default_literal(script: GDScript, method_name: StringName, param_index: int) -> String:
	if script == null or param_index < 0:
		return ""
	var current := script
	while current != null:
		for item in current.get_script_method_list():
			var info: Dictionary = item
			if String(info.get("name", "")) != String(method_name):
				continue
			var args: Array = info.get("args", [])
			var defaults: Array = info.get("default_args", [])
			if defaults.is_empty():
				return ""
			var first_default := args.size() - defaults.size()
			if param_index < first_default:
				return ""
			return _cli_default_literal(defaults[param_index - first_default])
		current = current.get_base_script()
	return ""


func _cli_default_literal(value: Variant) -> String:
	match typeof(value):
		TYPE_NIL:
			return ""
		TYPE_BOOL:
			return "true" if bool(value) else "false"
		TYPE_INT, TYPE_FLOAT:
			return str(value)
		TYPE_STRING, TYPE_STRING_NAME:
			return String(value)
		_:
			return str(value)


func _slots_ok(slots: Array, label: String, method_name: StringName) -> bool:
	var option_names := {}
	var varargs := 0
	var arguments: Array = []
	for item in slots:
		var slot: Dictionary = item
		var arity := String(slot.get("arity", "1"))
		var parsed := CliArity.parse(arity)
		if not bool(parsed.get("ok", false)):
			push_error("Cli: %s.%s %s" % [label, method_name, String(parsed.get("message", "bad arity")).trim_prefix("Cli: ")])
			return false
		if String(slot.get("kind", "")) == "option":
			var names: PackedStringArray = slot.get("names", PackedStringArray())
			if names.is_empty():
				push_error("Cli: %s.%s option has no names." % [label, method_name])
				return false
			for option_name in names:
				var key := String(option_name)
				if option_names.has(key):
					push_error("Cli: %s.%s duplicate option '%s'." % [label, method_name, key])
					return false
				option_names[key] = true
		elif String(slot.get("kind", "")) == "argument":
			arguments.append(slot)
			if bool(slot.get("multi", false)) or arity == "1..*" or arity == "*" or arity == "0..*":
				varargs += 1
	if varargs > 1:
		push_error("Cli: %s.%s has more than one varargs argument." % [label, method_name])
		return false
	if varargs == 1:
		var last: Dictionary = arguments[arguments.size() - 1]
		if not bool(last.get("multi", false)):
			push_error("Cli: %s.%s varargs must be last among positionals." % [label, method_name])
			return false
	return true


func _is_style_b_dto(script: GDScript) -> bool:
	if script == null:
		return false
	var current := script
	while current != null:
		for item in ReflectionUtils.get_variable_list(current):
			var info := item as VariableInfo
			if info == null or info.is_static:
				continue
			var field := StringName(String(info.name))
			if AnnotationUtils.has_annotation(current, Option, field):
				return true
			if AnnotationUtils.has_annotation(script, Option, field):
				return true
			if AnnotationUtils.has_annotation(current, Argument, field):
				return true
			if AnnotationUtils.has_annotation(script, Argument, field):
				return true
		current = current.get_base_script()
	return false


func _dto_illegal(dto_script: GDScript, label: String, method_name: StringName) -> bool:
	var dto_label := _label(dto_script)
	if not _is_refcounted(dto_script):
		push_error("Cli: %s.%s DTO %s must extend RefCounted." % [label, method_name, dto_label])
		return true
	if AnnotationUtils.has_annotation(dto_script, Component):
		push_error("Cli: %s.%s DTO %s cannot be @Component." % [label, method_name, dto_label])
		return true
	if AnnotationUtils.has_annotation(dto_script, Command):
		push_error("Cli: %s.%s DTO %s cannot be a @Command host." % [label, method_name, dto_label])
		return true
	# Nested DTO fields are out of v1.
	var current := dto_script
	while current != null:
		for item in ReflectionUtils.get_variable_list(current):
			var info := item as VariableInfo
			if info == null or info.is_static:
				continue
			var type_class := String(info.type_class)
			if type_class.is_empty() or int(info.type) != TYPE_OBJECT:
				continue
			var nested := _dto_script(type_class)
			if nested != null and _is_style_b_dto(nested):
				push_error("Cli: %s.%s nested DTO fields are not supported in v1." % [label, method_name])
				return true
		current = current.get_base_script()
	return false


func _return_ok(plan: BindPlan, label: String, method_name: StringName) -> bool:
	if plan.return_void or plan.return_type == TYPE_NIL:
		return true
	if plan.return_type == TYPE_INT:
		return true
	if plan.return_class == "CliResult":
		return true
	push_error("Cli: %s.%s return must be void, int, or CliResult." % [label, method_name])
	return false


func _illegal_combo(script: GDScript, label: String) -> bool:
	for mark_name in ["View", "Model", "Controller", "RestController", "McpServer", "Pooled", "Aspect", "Scene"]:
		var mark := _global(mark_name)
		if mark != null and AnnotationUtils.has_annotation(script, mark):
			push_error("Cli: %s cannot combine @Command with @%s." % [label, mark_name])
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


func _returns_void(script: GDScript, method_name: StringName) -> bool:
	var source := script.source_code
	var needle := "func %s" % method_name
	var start := source.find(needle)
	if start == -1:
		return false
	var line_end := source.find("\n", start)
	var header := source.substr(start) if line_end == -1 else source.substr(start, line_end - start)
	return header.find("-> void") != -1 or header.find("->void") != -1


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


func _is_refcounted(script: GDScript) -> bool:
	var base := script.get_instance_base_type()
	return base == &"RefCounted" or ClassDB.is_parent_class(base, &"RefCounted")


func _dto_script(type_class: String) -> GDScript:
	if type_class.is_empty():
		return null
	return _global(type_class)


func _global(mark_name: String) -> GDScript:
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == mark_name:
			return load(String(entry.get("path", ""))) as GDScript
	return null


func _label(script: GDScript) -> String:
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name
