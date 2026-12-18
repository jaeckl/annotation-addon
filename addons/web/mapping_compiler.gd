class_name MappingCompiler
extends RefCounted

## Builds bind plans from a controller script. Does not call handlers.
const _VERBS := {
	"GetMapping": "GET",
	"PostMapping": "POST",
	"PutMapping": "PUT",
	"PatchMapping": "PATCH",
	"DeleteMapping": "DELETE",
}


func compile(script: GDScript, instance: Object) -> Array:
	var rows: Array = []
	if script == null:
		push_error("Web: mapping compile needs a script.")
		return rows
	var label := _label(script)
	if instance is Node:
		push_error("Web: %s is a Node. A REST controller extends RefCounted." % label)
		return rows
	if not _is_refcounted(script):
		push_error("Web: %s must extend RefCounted." % label)
		return rows
	if _marked(script, "Controller") or _marked(script, "View") or _marked(script, "Model"):
		push_error("Web: %s cannot combine @RestController with a screen mark." % label)
		return rows
	if _marked(script, "McpServer") or _marked(script, "Command"):
		push_error("Web: %s cannot combine @RestController with @McpServer or @Command." % label)
		return rows
	var prefix := _class_prefix(script, label)
	if prefix == "!":
		return rows
	_check_cors(script, label)
	var methods := _methods(script)
	for method_name in methods:
		var info: Dictionary = methods[method_name]
		var mappings := _method_mappings(script, method_name)
		if mappings.is_empty():
			continue
		if bool(info.get("static", false)):
			push_error("Web: %s.%s is static and cannot be a handler." % [label, method_name])
			continue
		if _lifecycle(script, method_name):
			push_error("Web: %s.%s is a lifecycle method and cannot be a handler." % [label, method_name])
			continue
		if _awaits(script, method_name):
			push_error("Web: %s.%s cannot await." % [label, method_name])
			continue
		var plan := _bind_plan(script, method_name, label)
		if plan.is_empty() and _parameter_count(script, method_name) > 0:
			continue
		if plan.has("error"):
			continue
		for mapping in mappings:
			var joined := _join(prefix, String(mapping.get("path", "")), label)
			if joined.is_empty():
				continue
			var problem := _path_problem(joined, plan, label, method_name)
			if not problem.is_empty():
				push_error(problem)
				continue
			var verb := String(mapping.get("verb", "*"))
			var consumes := String(mapping.get("consumes", ""))
			if consumes.is_empty() and bool(plan.get("has_parts", false)):
				consumes = "multipart/form-data"
			elif consumes.is_empty() and bool(plan.get("has_body", false)):
				consumes = "application/json"
			rows.append({
				"verb": verb,
				"pattern": joined,
				"controller": instance,
				"method": method_name,
				"label": label,
				"params": plan.get("params", []),
				"consumes": consumes,
				"produces": String(mapping.get("produces", "application/json")),
				"status": _status(script, method_name),
				"return_type": int(info.get("return_type", TYPE_NIL)),
				"return_class": String(info.get("return_class", "")),
				"return_void": _returns_void(script, method_name),
				"has_body": bool(plan.get("has_body", false)),
				"has_parts": bool(plan.get("has_parts", false)),
				"websocket": bool(mapping.get("websocket", false)),
				"cors": _cors(script, method_name, label),
			})
	return rows


func normalize_path(path: String) -> String:
	var raw := path.strip_edges()
	if raw.is_empty():
		return "/"
	var query := raw.find("?")
	if query != -1:
		raw = raw.substr(0, query)
	raw = raw.uri_decode()
	if not raw.begins_with("/"):
		raw = "/" + raw
	if raw.find("..") != -1:
		return ""
	if raw.length() > 1 and raw.ends_with("/"):
		raw = raw.substr(0, raw.length() - 1)
	return raw


func _class_prefix(script: GDScript, label: String) -> String:
	var rest: Variant = AnnotationUtils.get_annotation_initialized(script, RestController)
	var mapped: Variant = AnnotationUtils.get_annotation_initialized(script, RequestMapping)
	var rest_path := ""
	var map_path := ""
	if rest is RestController:
		rest_path = String((rest as RestController).path).strip_edges()
	if mapped is RequestMapping and not (mapped is GetMapping) and not (mapped is PostMapping) and not (mapped is PutMapping) and not (mapped is PatchMapping) and not (mapped is DeleteMapping):
		map_path = String((mapped as RequestMapping).path).strip_edges()
	if not rest_path.is_empty() and not map_path.is_empty() and rest_path != map_path:
		push_error("Web: %s sets two different class paths." % label)
		return "!"
	var prefix := rest_path if not rest_path.is_empty() else map_path
	if prefix.is_empty():
		return ""
	if not prefix.begins_with("/"):
		push_error("Web: %s path must start with /." % label)
		return "!"
	return prefix


func _method_mappings(script: GDScript, method_name: StringName) -> Array:
	var found: Array = []
	var current := script
	while current != null:
		var bucket := {"found": found}
		AnnotationUtils.for_each_annotation_initialized(RequestMapping, current, _take_mapping.bind(bucket, method_name))
		AnnotationUtils.for_each_annotation_initialized(WebSocketMapping, current, _take_websocket.bind(bucket, method_name))
		current = current.get_base_script()
	return found


func _take_mapping(annotation: Object, target: Object, bucket: Dictionary, method_name: StringName) -> void:
	if not (target is FunctionInfo):
		return
	var info := target as FunctionInfo
	if info.name != method_name:
		return
	var mapping := annotation as RequestMapping
	if mapping == null:
		return
	var verb := mapping.method.strip_edges().to_upper()
	var mark_name := String(annotation.get_script().get_global_name()) if annotation.get_script() != null else ""
	if _VERBS.has(mark_name):
		verb = String(_VERBS[mark_name])
	if verb.is_empty():
		verb = "*"
	bucket["found"].append({
		"path": mapping.path,
		"verb": verb,
		"consumes": mapping.consumes,
		"produces": mapping.produces if not mapping.produces.is_empty() else "application/json",
		"websocket": false,
	})


func _take_websocket(annotation: Object, target: Object, bucket: Dictionary, method_name: StringName) -> void:
	if not (target is FunctionInfo):
		return
	var info := target as FunctionInfo
	if info.name != method_name:
		return
	var mapping := annotation as WebSocketMapping
	if mapping == null:
		return
	bucket["found"].append({
		"path": mapping.path,
		"verb": "GET",
		"consumes": "",
		"produces": "application/json",
		"websocket": true,
	})


func _bind_plan(script: GDScript, method_name: StringName, label: String) -> Dictionary:
	var params: Array = []
	var bodies := 0
	var parts := 0
	var list := ReflectionUtils.get_parameter_list(script, method_name)
	for item in list:
		var parameter := item as ParameterInfo
		if parameter == null:
			continue
		var bound := _bind_one(script, method_name, parameter, label)
		if bound.is_empty():
			return {"error": true}
		if String(bound.get("source", "")) == "body":
			bodies += 1
		if String(bound.get("source", "")) == "part":
			parts += 1
		params.append(bound)
	if bodies > 1:
		push_error("Web: %s.%s has more than one @RequestBody." % [label, method_name])
		return {"error": true}
	if bodies > 0 and parts > 0:
		push_error("Web: %s.%s cannot mix @RequestBody and @RequestPart." % [label, method_name])
		return {"error": true}
	return {"params": params, "has_body": bodies == 1, "has_parts": parts > 0}


func _bind_one(script: GDScript, method_name: StringName, parameter: ParameterInfo, label: String) -> Dictionary:
	var pname := String(parameter.name)
	var path_mark: Variant = AnnotationUtils.get_annotation_initialized(script, PathVariable, method_name, parameter.name)
	var query_mark: Variant = AnnotationUtils.get_annotation_initialized(script, RequestParam, method_name, parameter.name)
	var body_mark: Variant = AnnotationUtils.get_annotation_initialized(script, RequestBody, method_name, parameter.name)
	var header_mark: Variant = AnnotationUtils.get_annotation_initialized(script, RequestHeader, method_name, parameter.name)
	var part_mark: Variant = AnnotationUtils.get_annotation_initialized(script, RequestPart, method_name, parameter.name)
	var marks := 0
	if path_mark != null:
		marks += 1
	if query_mark != null:
		marks += 1
	if body_mark != null:
		marks += 1
	if header_mark != null:
		marks += 1
	if part_mark != null:
		marks += 1
	if marks > 1:
		push_error("Web: %s.%s parameter %s has more than one bind mark." % [label, method_name, pname])
		return {}
	var type_code := parameter.type
	var type_class := String(parameter.type_class)
	if path_mark is PathVariable:
		var path_name := String((path_mark as PathVariable).name).strip_edges()
		if path_name.is_empty():
			path_name = pname
		return {"source": "path", "name": path_name, "type": type_code, "type_class": type_class, "required": true, "default": ""}
	if query_mark is RequestParam:
		var query := query_mark as RequestParam
		var query_name := query.name.strip_edges()
		if query_name.is_empty():
			query_name = pname
		return {"source": "query", "name": query_name, "type": type_code, "type_class": type_class, "required": query.required, "default": query.default_value}
	if header_mark is RequestHeader:
		var header := header_mark as RequestHeader
		var header_name := header.name.strip_edges()
		if header_name.is_empty():
			header_name = pname
		return {"source": "header", "name": header_name.to_lower(), "type": type_code, "type_class": type_class, "required": header.required, "default": header.default_value}
	if part_mark is RequestPart:
		var part := part_mark as RequestPart
		var part_name := part.name.strip_edges()
		if part_name.is_empty():
			part_name = pname
		return {"source": "part", "name": part_name, "type": type_code, "type_class": type_class, "required": part.required, "default": ""}
	if body_mark is RequestBody:
		if type_code == TYPE_DICTIONARY or type_code == TYPE_ARRAY:
			return {"source": "body", "name": pname, "type": type_code, "type_class": type_class, "required": (body_mark as RequestBody).required, "default": ""}
		if type_class.is_empty():
			push_error("Web: %s.%s @RequestBody needs Dictionary, Array, or a class." % [label, method_name])
			return {}
		if _global("Mapper") == null:
			push_error("Web: %s.%s @RequestBody %s needs serialize." % [label, method_name, type_class])
			return {}
		var body_script := _global(type_class)
		if body_script == null:
			push_error("Web: %s.%s @RequestBody %s is not a global class." % [label, method_name, type_class])
			return {}
		return {
			"source": "body",
			"name": pname,
			"type": type_code,
			"type_class": type_class,
			"body_script": body_script,
			"required": (body_mark as RequestBody).required,
			"default": "",
		}
	if type_class == "WebExchange" or type_class == "WebRequest" or type_class == "WebPrincipal" or type_class == "WebSocketSession":
		var source := "exchange"
		match type_class:
			"WebRequest":
				source = "request"
			"WebPrincipal":
				source = "principal"
			"WebSocketSession":
				source = "websocket"
		return {"source": source, "name": pname, "type": type_code, "type_class": type_class, "required": false, "default": ""}
	push_error("Web: %s.%s parameter %s has no bind mark." % [label, method_name, pname])
	return {}


func _path_problem(pattern: String, plan: Dictionary, label: String, method_name: StringName) -> String:
	var names := {}
	for piece in pattern.split("/", false):
		if piece.begins_with("{") and piece.ends_with("}") and piece.length() > 2:
			names[piece.substr(1, piece.length() - 2)] = true
	var bound := {}
	for item in plan.get("params", []):
		var param: Dictionary = item
		if String(param.get("source", "")) != "path":
			continue
		var path_name := String(param.get("name", ""))
		bound[path_name] = true
		if not names.has(path_name):
			return "Web: %s.%s @PathVariable %s is not in the path." % [label, method_name, path_name]
	for path_name in names:
		if not bound.has(path_name):
			return "Web: %s.%s path {%s} has no @PathVariable." % [label, method_name, path_name]
	return ""


func _join(prefix: String, method_path: String, label: String) -> String:
	var tail := method_path.strip_edges()
	if not tail.is_empty() and not tail.begins_with("/"):
		push_error("Web: %s path must start with /." % label)
		return ""
	var joined := prefix
	if joined.is_empty():
		joined = tail if not tail.is_empty() else "/"
	elif not tail.is_empty() and tail != "/":
		if joined.ends_with("/"):
			joined = joined.substr(0, joined.length() - 1)
		joined += tail
	return normalize_path(joined)


func _status(script: GDScript, method_name: StringName) -> int:
	var method_mark: Variant = AnnotationUtils.get_annotation_initialized(script, ResponseStatus, method_name)
	if method_mark is ResponseStatus:
		return (method_mark as ResponseStatus).code
	var class_mark: Variant = AnnotationUtils.get_annotation_initialized(script, ResponseStatus)
	if class_mark is ResponseStatus:
		return (class_mark as ResponseStatus).code
	return 200


func _check_cors(script: GDScript, label: String) -> void:
	var mark: Variant = AnnotationUtils.get_annotation_initialized(script, CrossOrigin)
	if mark is CrossOrigin:
		_cors_ok(mark as CrossOrigin, label)


func _cors(script: GDScript, method_name: StringName, label: String) -> Dictionary:
	var method_mark: Variant = AnnotationUtils.get_annotation_initialized(script, CrossOrigin, method_name)
	var class_mark: Variant = AnnotationUtils.get_annotation_initialized(script, CrossOrigin)
	var mark: CrossOrigin = null
	if method_mark is CrossOrigin:
		mark = method_mark as CrossOrigin
	elif class_mark is CrossOrigin:
		mark = class_mark as CrossOrigin
	if mark == null:
		return {}
	if not _cors_ok(mark, label):
		return {}
	var origins: Array = []
	for item in mark.origins:
		origins.append(String(item))
	if origins.is_empty():
		origins.append("*")
	var methods: Array = []
	for item in mark.methods:
		methods.append(String(item).to_upper())
	var headers: Array = []
	for item in mark.headers:
		headers.append(String(item))
	return {
		"origins": origins,
		"methods": methods,
		"headers": headers,
		"allow_credentials": mark.allow_credentials,
		"max_age": mark.max_age,
	}


func _cors_ok(mark: CrossOrigin, label: String) -> bool:
	var wildcard := mark.origins.is_empty() or mark.origins.has("*")
	if mark.allow_credentials and wildcard:
		push_error("Web: %s @CrossOrigin cannot allow credentials with origin *." % label)
		return false
	return true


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


func _parameter_count(script: GDScript, method_name: StringName) -> int:
	return ReflectionUtils.get_parameter_list(script, method_name).size()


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


func _marked(script: GDScript, mark_name: String) -> bool:
	var mark := _global(mark_name)
	return mark != null and AnnotationUtils.has_annotation(script, mark)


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
