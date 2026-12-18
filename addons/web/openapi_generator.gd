class_name OpenApiGenerator
extends RefCounted

## Builds an OpenAPI 3 document Dictionary from a MappingRegistry scan.
## Annotations remain the source of truth; this only reads compiled rows.


func build(registry: MappingRegistry, title: String = "API", version: String = "1.0.0") -> Dictionary:
	var paths := {}
	if registry == null:
		return _document(title, version, paths)
	for item in registry.rows:
		var row: Dictionary = item
		var pattern := _openapi_path(String(row.get("pattern", "/")))
		var verb := String(row.get("verb", "GET")).to_lower()
		if verb.is_empty() or verb == "*":
			continue
		var path_item: Dictionary = paths.get(pattern, {})
		path_item[verb] = _operation(row)
		paths[pattern] = path_item
	return _document(title, version, paths)


func to_json(registry: MappingRegistry, title: String = "API", version: String = "1.0.0") -> String:
	return JSON.stringify(build(registry, title, version))


func _document(title: String, version: String, paths: Dictionary) -> Dictionary:
	return {
		"openapi": "3.0.3",
		"info": {"title": title, "version": version},
		"paths": paths,
	}


func _operation(row: Dictionary) -> Dictionary:
	var operation := {
		"operationId": "%s_%s" % [row.get("label", "api"), row.get("method", "handler")],
		"responses": {
			str(int(row.get("status", 200))): {
				"description": "OK",
			},
		},
	}
	var parameters: Array = []
	for item in row.get("params", []):
		var param: Dictionary = item
		var source := String(param.get("source", ""))
		if source == "path" or source == "query" or source == "header":
			parameters.append({
				"name": String(param.get("name", "")),
				"in": source,
				"required": bool(param.get("required", source == "path")),
				"schema": _schema(param),
			})
		elif source == "body" or source == "part":
			operation["requestBody"] = {
				"required": bool(param.get("required", true)),
				"content": {
					_consumes(row): {"schema": _schema(param)},
				},
			}
	if not parameters.is_empty():
		operation["parameters"] = parameters
	var produces := String(row.get("produces", "application/json"))
	if produces.is_empty():
		produces = "application/json"
	operation["responses"][str(int(row.get("status", 200)))]["content"] = {
		produces: {"schema": {"type": "object"}},
	}
	return operation


func _consumes(row: Dictionary) -> String:
	var consumes := String(row.get("consumes", "application/json"))
	if consumes.is_empty():
		return "application/json"
	return consumes


func _schema(param: Dictionary) -> Dictionary:
	var type_code := int(param.get("type", TYPE_NIL))
	match type_code:
		TYPE_INT:
			return {"type": "integer"}
		TYPE_FLOAT:
			return {"type": "number"}
		TYPE_BOOL:
			return {"type": "boolean"}
		TYPE_ARRAY:
			return {"type": "array", "items": {"type": "string"}}
		TYPE_DICTIONARY:
			return {"type": "object"}
		_:
			var type_class := String(param.get("type_class", ""))
			if not type_class.is_empty():
				return {"type": "object", "title": type_class}
			return {"type": "string"}


func _openapi_path(pattern: String) -> String:
	var pieces: PackedStringArray = PackedStringArray()
	for piece in pattern.split("/", false):
		if piece.begins_with("{") and piece.ends_with("}") and piece.length() > 2:
			pieces.append("{%s}" % piece.substr(1, piece.length() - 2))
		else:
			pieces.append(piece)
	if pieces.is_empty():
		return "/"
	return "/" + "/".join(pieces)
