class_name CliBinder
extends RefCounted

## Converts parsed string slots, prepares/validates, and builds call arguments.
## Prefers FieldMapper when present; falls back to scalar rules.
## Style A: prepare/validate annotations on method parameters.
## Style B: FieldMapper fill, then Preparer.prepare / Validator.validate on the DTO.
var mapper: FieldMapper = null


func bind(node: CommandNode, values: Dictionary, context: CliContext) -> Dictionary:
	if node == null or node.bind_plan == null:
		return {"ok": true, "args": []}
	var plan := node.bind_plan
	var field_mapper := mapper if mapper != null else _default_mapper()
	if plan.style == BindPlan.STYLE_B:
		return _bind_style_b(plan, values, context, field_mapper)
	return _bind_style_a(plan, values, context, field_mapper)


func _bind_style_a(plan: BindPlan, values: Dictionary, context: CliContext, field_mapper: FieldMapper) -> Dictionary:
	var by_index := {}
	for item in plan.slots:
		var slot: Dictionary = item
		var index := int(slot.get("param_index", -1))
		var converted := _convert_slot(slot, values, field_mapper)
		if not bool(converted.get("ok", false)):
			return converted
		var prepared := _prepare_value(slot, converted.get("value"))
		if not bool(prepared.get("ok", false)):
			return prepared
		var validated := _validate_value(slot, prepared.get("value"))
		if not bool(validated.get("ok", false)):
			return validated
		by_index[index] = validated.get("value")
	var args: Array = []
	for i in plan.param_count:
		if i == plan.context_param_index:
			args.append(context)
		elif by_index.has(i):
			args.append(by_index[i])
		else:
			return {"ok": false, "message": "Cli: internal bind gap at %s." % i}
	return {"ok": true, "args": args}


func _bind_style_b(plan: BindPlan, values: Dictionary, context: CliContext, field_mapper: FieldMapper) -> Dictionary:
	if plan.dto_script == null:
		return {"ok": false, "message": "Cli: missing DTO script."}
	var source := {}
	for item in plan.slots:
		var slot: Dictionary = item
		var field := String(slot.get("field", ""))
		if field.is_empty():
			continue
		var key := String(slot.get("key", ""))
		if not values.has(key):
			continue
		var raw: Variant = values[key]
		if raw is PackedStringArray:
			source[field] = raw
		else:
			source[field] = String(raw)
	var dto: Object = null
	if field_mapper != null:
		dto = field_mapper.create(plan.dto_script, source)
		if dto == null:
			return {"ok": false, "message": "Cli: could not map DTO fields."}
	else:
		dto = plan.dto_script.new()
		for field in source.keys():
			var slot := _slot_for_field(plan, String(field))
			var converted := _convert_raw(slot, source[field], null)
			if not bool(converted.get("ok", false)):
				return converted
			dto.set(StringName(String(field)), converted.get("value"))
	if not _prepare_object(dto):
		return {"ok": false, "message": "Cli: prepare failed."}
	var violations := _validate_object(dto)
	if not violations.is_empty():
		var first := violations[0] as Violation
		if first != null:
			return {"ok": false, "message": "Cli: %s: %s" % [first.member, first.message]}
		return {"ok": false, "message": "Cli: validation failed."}
	var args: Array = []
	for i in plan.param_count:
		if i == plan.context_param_index:
			args.append(context)
		elif i == plan.dto_param_index:
			args.append(dto)
		else:
			return {"ok": false, "message": "Cli: internal DTO bind gap at %s." % i}
	return {"ok": true, "args": args}


func _convert_slot(slot: Dictionary, values: Dictionary, field_mapper: FieldMapper) -> Dictionary:
	var key := String(slot.get("key", ""))
	if not values.has(key):
		if bool(slot.get("flag", false)):
			return {"ok": true, "value": false}
		if bool(slot.get("multi", false)):
			return {"ok": true, "value": PackedStringArray()}
		return {"ok": true, "value": _empty_for(int(slot.get("type", TYPE_NIL)))}
	return _convert_raw(slot, values[key], field_mapper)


func _convert_raw(slot: Dictionary, raw: Variant, field_mapper: FieldMapper) -> Dictionary:
	var type_code := int(slot.get("type", TYPE_NIL))
	var type_class := String(slot.get("type_class", ""))
	var label := _slot_label(slot)
	if raw is PackedStringArray:
		if type_code == TYPE_PACKED_STRING_ARRAY or type_class == "PackedStringArray":
			return {"ok": true, "value": raw}
		if type_code == TYPE_ARRAY:
			var as_array: Array = []
			for item in raw:
				as_array.append(String(item))
			return {"ok": true, "value": as_array}
		if bool(slot.get("multi", false)):
			return {"ok": false, "message": "Cli: %s expects %s." % [label, _type_name(type_code, type_class)]}
		# Multi collected but target is scalar: take first only when arity max is 1 — else error.
		var gathered: PackedStringArray = raw
		if gathered.size() == 1:
			return _convert_raw(slot, String(gathered[0]), field_mapper)
		return {"ok": false, "message": "Cli: %s expects a single value." % label}
	var text := String(raw)
	if field_mapper != null:
		var outcome := field_mapper.convert(type_code, text, type_class)
		if bool(outcome.get("ok", false)):
			return {"ok": true, "value": outcome.get("value")}
		var detail := String(outcome.get("message", ""))
		if detail.is_empty():
			detail = "%s expects %s, got '%s'." % [label, _type_name(type_code, type_class), text]
		elif not detail.begins_with("Cli:"):
			detail = "Cli: %s" % detail.trim_prefix("Map: ")
		return {"ok": false, "message": detail if detail.begins_with("Cli:") else "Cli: %s" % detail}
	return _scalar_convert(text, type_code, type_class, label)


func _scalar_convert(text: String, type_code: int, type_class: String, label: String) -> Dictionary:
	if type_code == TYPE_NIL or type_code == TYPE_STRING:
		return {"ok": true, "value": text}
	if type_code == TYPE_STRING_NAME:
		return {"ok": true, "value": StringName(text)}
	if type_code == TYPE_INT:
		if not text.is_valid_int():
			return {"ok": false, "message": "Cli: %s expects int, got '%s'." % [label, text]}
		return {"ok": true, "value": text.to_int()}
	if type_code == TYPE_FLOAT:
		if not text.is_valid_float():
			return {"ok": false, "message": "Cli: %s expects float, got '%s'." % [label, text]}
		return {"ok": true, "value": text.to_float()}
	if type_code == TYPE_BOOL:
		var lowered := text.strip_edges().to_lower()
		if lowered != "true" and lowered != "false":
			return {"ok": false, "message": "Cli: %s expects bool, got '%s'." % [label, text]}
		return {"ok": true, "value": lowered == "true"}
	if type_code == TYPE_PACKED_STRING_ARRAY or type_class == "PackedStringArray":
		return {"ok": true, "value": PackedStringArray(text.split(",", false))}
	return {"ok": false, "message": "Cli: %s has an unsupported type." % label}


func _prepare_value(slot: Dictionary, value: Variant) -> Dictionary:
	var field := String(slot.get("field", ""))
	if not field.is_empty():
		return {"ok": true, "value": value}
	if _global("Preparer") == null:
		return {"ok": true, "value": value}
	var script := slot.get("host_script") as GDScript
	var method := String(slot.get("method", ""))
	var param_name := String(slot.get("param_name", ""))
	if script == null or method.is_empty() or param_name.is_empty():
		return {"ok": true, "value": value}
	return _prepare_parameter(script, StringName(method), StringName(param_name), value, int(slot.get("type", TYPE_NIL)))


func _validate_value(slot: Dictionary, value: Variant) -> Dictionary:
	var field := String(slot.get("field", ""))
	if not field.is_empty():
		return {"ok": true, "value": value}
	if _global("Validator") == null:
		return {"ok": true, "value": value}
	var script := slot.get("host_script") as GDScript
	var method := String(slot.get("method", ""))
	var param_name := String(slot.get("param_name", ""))
	if script == null or method.is_empty() or param_name.is_empty():
		return {"ok": true, "value": value}
	return _validate_parameter(script, StringName(method), StringName(param_name), value)


func _prepare_parameter(script: GDScript, method: StringName, param_name: StringName, value: Variant, type_code: int) -> Dictionary:
	var walker := _ParamPrepare.new(String(method), String(param_name), value, type_code)
	var current := script
	while current != null:
		AnnotationUtils.for_each_annotation_initialized(Preparation, current, walker.take)
		if not walker.ok:
			var detail := walker.message
			if not detail.begins_with("Cli:"):
				detail = "Cli: %s" % detail
			return {"ok": false, "message": detail}
		current = current.get_base_script()
	return {"ok": true, "value": walker.value}


func _validate_parameter(script: GDScript, method: StringName, param_name: StringName, value: Variant) -> Dictionary:
	var checker := _ParamValidate.new(String(method), String(param_name), value)
	var current := script
	while current != null:
		AnnotationUtils.for_each_annotation_initialized(Constraint, current, checker.take)
		current = current.get_base_script()
	if checker.violations.is_empty():
		return {"ok": true, "value": value}
	var first: Dictionary = checker.violations[0]
	return {"ok": false, "message": "Cli: %s: %s" % [first.get("member", param_name), first.get("message", "invalid")]}


func _prepare_object(instance: Object) -> bool:
	if _global("Preparer") == null:
		return true
	return Preparer.prepare(instance)


func _validate_object(instance: Object) -> Array:
	if _global("Validator") == null:
		return []
	return Validator.validate(instance)


func _slot_for_field(plan: BindPlan, field: String) -> Dictionary:
	for item in plan.slots:
		var slot: Dictionary = item
		if String(slot.get("field", "")) == field:
			return slot
	return {"kind": "argument", "name": field, "type": TYPE_STRING, "type_class": ""}


func _slot_label(slot: Dictionary) -> String:
	if String(slot.get("kind", "")) == "option":
		var names: PackedStringArray = slot.get("names", PackedStringArray())
		if not names.is_empty():
			return String(names[0])
	return String(slot.get("name", "value"))


func _type_name(type_code: int, type_class: String) -> String:
	if not type_class.is_empty():
		return type_class
	match type_code:
		TYPE_INT:
			return "int"
		TYPE_FLOAT:
			return "float"
		TYPE_BOOL:
			return "bool"
		TYPE_STRING:
			return "String"
		_:
			return "value"


func _empty_for(type_code: int) -> Variant:
	match type_code:
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		TYPE_STRING_NAME:
			return &""
		TYPE_PACKED_STRING_ARRAY:
			return PackedStringArray()
		TYPE_ARRAY:
			return []
		_:
			return ""


func _default_mapper() -> FieldMapper:
	if _global("FieldMapper") == null:
		return null
	return FieldMapper.new()


func _global(type_name: String) -> GDScript:
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == type_name:
			return load(String(entry.get("path", ""))) as GDScript
	return null


class _ParamPrepare:
	extends RefCounted

	var method: String
	var param: String
	var value: Variant
	var type_code: int
	var ok := true
	var message := ""

	func _init(method_name: String, param_name: String, start: Variant, wanted_type: int) -> void:
		method = method_name
		param = param_name
		value = start
		type_code = wanted_type

	func take(annotation: Object, target: Object) -> void:
		if not ok:
			return
		var preparation := annotation as Preparation
		if preparation == null or not (target is ParameterInfo):
			return
		var info := target as ParameterInfo
		if String(info.function) != method or String(info.name) != param:
			return
		preparation.reset()
		var result: Variant = preparation.apply(value)
		if preparation.failed():
			ok = false
			message = preparation.failure_message()
			return
		if type_code != TYPE_NIL and typeof(result) != type_code and not (type_code == TYPE_FLOAT and typeof(result) == TYPE_INT):
			ok = false
			message = "prepare result type mismatch for %s" % param
			return
		value = result


class _ParamValidate:
	extends RefCounted

	var method: String
	var param: String
	var value: Variant
	var violations: Array = []

	func _init(method_name: String, param_name: String, candidate: Variant) -> void:
		method = method_name
		param = param_name
		value = candidate

	func take(annotation: Object, target: Object) -> void:
		var constraint := annotation as Constraint
		if constraint == null or not (target is ParameterInfo):
			return
		var info := target as ParameterInfo
		if String(info.function) != method or String(info.name) != param:
			return
		if constraint.is_valid(value):
			return
		violations.append({
			"member": param,
			"message": constraint.violation_message(value),
		})
