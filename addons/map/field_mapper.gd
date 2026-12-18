class_name FieldMapper
extends RefCounted

## Fills typed objects from Dictionaries and converts single values through
## ConvertsRegistry. Nested Dictionaries fill nested script fields up to
## max_depth. Unknown source keys are ignored. Failed fill is all-or-nothing.

const DEFAULT_MAX_DEPTH := 8

var registry: ConvertsRegistry
var max_depth: int = DEFAULT_MAX_DEPTH
var _failed := false
var _message := ""


func _init(converts: ConvertsRegistry = null) -> void:
	registry = converts if converts != null else ConvertsRegistry.with_defaults()


func fill(instance: Object, source: Dictionary) -> bool:
	_failed = false
	_message = ""
	if instance == null:
		_error("Map: fill needs an instance.")
		return false
	if source == null:
		_error("Map: fill needs a source dictionary.")
		return false
	return _fill_into(instance, source, 0)


func create(script: GDScript, source: Dictionary) -> Object:
	_failed = false
	_message = ""
	if script == null:
		_error("Map: create needs a class.")
		return null
	var instance: Object = script.new()
	if instance == null:
		_error("Map: %s could not be constructed." % _script_name(script))
		return null
	if not fill(instance, source):
		if instance is Node and is_instance_valid(instance):
			(instance as Node).free()
		return null
	return instance


func convert(target_type: int, value: Variant, target_class: String = "", pinned_id: String = "") -> Dictionary:
	_failed = false
	_message = ""
	if registry == null:
		_error("Map: convert needs a registry.")
		return {"ok": false, "value": value, "message": _message}
	return registry.convert(value, target_type, target_class, pinned_id)


func convert_member(script: GDScript, member_name: StringName, value: Variant) -> Dictionary:
	_failed = false
	_message = ""
	if script == null:
		return {"ok": true, "value": value, "message": ""}
	var field := _find_field(script, String(member_name))
	if field.is_empty():
		_error("Map: %s has no field %s." % [_script_name(script), String(member_name)])
		return {"ok": false, "value": value, "message": _message}
	var pin := _pin_for(script, String(member_name))
	# Bare convert() binds Object.convert (2 args). Keep FieldMapper.convert API; call self.
	return self.convert(int(field["type"]), value, String(field["class"]), pin)


func _fill_into(instance: Object, source: Dictionary, depth: int) -> bool:
	if depth > max_depth:
		_error("Map: nested fill exceeded depth %s." % max_depth)
		return false
	var script := instance.get_script() as GDScript
	if script == null:
		_error("Map: target has no script.")
		return false
	var fields := _fields(script)
	var pending: Array = []
	for key in source.keys():
		var key_text := String(key)
		if not fields.has(key_text):
			continue
		var field: Dictionary = fields[key_text]
		var raw: Variant = source[key]
		var converted := _convert_field(script, field, raw, depth)
		if not bool(converted.get("ok", false)):
			return false
		pending.append({"name": key_text, "value": converted["value"]})
	for item in pending:
		instance.set(StringName(String(item["name"])), item["value"])
	return true


func _convert_field(owner_script: GDScript, field: Dictionary, raw: Variant, depth: int) -> Dictionary:
	var type_code := int(field["type"])
	var type_class := String(field["class"])
	var pin := _pin_for(owner_script, String(field["name"]))
	if type_code == TYPE_OBJECT and not type_class.is_empty() and typeof(raw) == TYPE_DICTIONARY:
		var nested_script := _global(type_class)
		if nested_script == null:
			_error("Map: %s is not a class." % type_class)
			return {"ok": false, "value": raw}
		var nested: Object = nested_script.new()
		if nested == null:
			_error("Map: %s could not be constructed." % type_class)
			return {"ok": false, "value": raw}
		if not _fill_into(nested, raw as Dictionary, depth + 1):
			if nested is Node and is_instance_valid(nested):
				(nested as Node).free()
			return {"ok": false, "value": raw}
		return {"ok": true, "value": nested}
	if registry == null:
		_error("Map: convert needs a registry.")
		return {"ok": false, "value": raw}
	var outcome := registry.convert(raw, type_code, type_class, pin)
	if not bool(outcome.get("ok", false)):
		_failed = true
		_message = String(outcome.get("message", ""))
		return outcome
	return outcome


func _pin_for(script: GDScript, member_name: String) -> String:
	var direct: Variant = AnnotationUtils.get_annotation_initialized(script, UseConverter, member_name)
	if direct is UseConverter:
		return String((direct as UseConverter).id).strip_edges()
	# Composed meta: any other annotation on the field whose class carries @UseConverter.
	for entry in ProjectSettings.get_global_class_list():
		var listed := String(entry.get("class", ""))
		if listed.is_empty() or listed == "UseConverter" or listed == "Converts":
			continue
		if String(entry.get("language", "")) != "GDScript":
			continue
		var base := String(entry.get("base", ""))
		if base != "GDScriptAnnotation" and not _extends_annotation(listed):
			continue
		var ann_script := load(String(entry.get("path", ""))) as GDScript
		if ann_script == null:
			continue
		if not AnnotationUtils.has_annotation(ann_script, UseConverter):
			continue
		if not AnnotationUtils.has_annotation(script, ann_script, member_name):
			continue
		var meta: Variant = AnnotationUtils.get_annotation_initialized(ann_script, UseConverter)
		if meta is UseConverter:
			return String((meta as UseConverter).id).strip_edges()
	return ""


func _extends_annotation(listed: String) -> bool:
	var bases := {}
	for entry in ProjectSettings.get_global_class_list():
		bases[String(entry.get("class", ""))] = String(entry.get("base", ""))
	var seen := {}
	var current := String(bases.get(listed, ""))
	while not current.is_empty() and not seen.has(current):
		if current == "GDScriptAnnotation":
			return true
		seen[current] = true
		current = String(bases.get(current, ""))
	return false


func _fields(script: GDScript) -> Dictionary:
	var found := {}
	var current := script
	while current != null:
		for item in ReflectionUtils.get_variable_list(current):
			var info := item as VariableInfo
			if info == null or info.is_static:
				continue
			var name := String(info.name)
			if name.is_empty() or found.has(name):
				continue
			found[name] = {
				"name": name,
				"type": int(info.type),
				"class": String(info.type_class),
			}
		current = current.get_base_script()
	return found


func _find_field(script: GDScript, member_name: String) -> Dictionary:
	var fields := _fields(script)
	if fields.has(member_name):
		return fields[member_name]
	return {}


func _global(global_name: String) -> GDScript:
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) != global_name:
			continue
		if String(entry.get("language", "")) != "GDScript":
			return null
		return load(String(entry.get("path", ""))) as GDScript
	return null


func _script_name(script: GDScript) -> String:
	if script == null:
		return "?"
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name


func _error(message: String) -> void:
	if _failed:
		return
	_failed = true
	_message = message
	push_error(message)
