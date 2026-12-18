class_name McpSchema
extends RefCounted

## Maps GDScript parameter types to JSON Schema fragments.


static func type_schema(type_code: int, type_class: String = "") -> Dictionary:
	match type_code:
		TYPE_STRING, TYPE_STRING_NAME:
			return {"type": "string"}
		TYPE_BOOL:
			return {"type": "boolean"}
		TYPE_INT:
			return {"type": "integer"}
		TYPE_FLOAT:
			return {"type": "number"}
		TYPE_DICTIONARY:
			return {"type": "object"}
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			return {"type": "array"}
		TYPE_NIL:
			return {}
		TYPE_OBJECT:
			if type_class == "McpExchange":
				return {}
			return {}
		_:
			return {}


static func supported(type_code: int, type_class: String = "") -> bool:
	if type_class == "McpExchange":
		return true
	match type_code:
		TYPE_STRING, TYPE_STRING_NAME, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_DICTIONARY, TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			return true
		_:
			return false


static func object_schema(properties: Dictionary, required: Array) -> Dictionary:
	var schema := {
		"type": "object",
		"properties": properties,
	}
	if not required.is_empty():
		schema["required"] = required
	return schema
