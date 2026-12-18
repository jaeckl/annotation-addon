class_name McpBinder
extends RefCounted

## Binds tools/call arguments to method parameters.


func bind(row: McpToolRow, arguments: Dictionary, exchange: McpExchange) -> Dictionary:
	if row == null or row.bind_plan == null:
		return {"ok": true, "args": []}
	var plan := row.bind_plan
	var by_index := {}
	for item in plan.slots:
		var slot: Dictionary = item
		var index := int(slot.get("param_index", -1))
		var key := String(slot.get("name", ""))
		var converted := _convert_slot(slot, arguments)
		if not bool(converted.get("ok", false)):
			return converted
		by_index[index] = converted.get("value")
	var args: Array = []
	for i in plan.param_count:
		if i == plan.exchange_param_index:
			args.append(exchange)
		elif by_index.has(i):
			args.append(by_index[i])
		else:
			return {"ok": false, "message": "Mcp: internal bind gap at %s." % i}
	return {"ok": true, "args": args}


func _convert_slot(slot: Dictionary, arguments: Dictionary) -> Dictionary:
	var key := String(slot.get("name", ""))
	var required := bool(slot.get("required", true))
	var type_code := int(slot.get("type", TYPE_NIL))
	if not arguments.has(key):
		if required:
			return {"ok": false, "message": "Mcp: missing argument '%s'." % key}
		if bool(slot.get("has_default", false)):
			return {"ok": true, "value": slot.get("default")}
		return {"ok": true, "value": _zero(type_code)}
	var raw: Variant = arguments[key]
	return _coerce(key, raw, type_code)


func _coerce(key: String, raw: Variant, type_code: int) -> Dictionary:
	match type_code:
		TYPE_STRING, TYPE_STRING_NAME:
			if typeof(raw) == TYPE_STRING or typeof(raw) == TYPE_STRING_NAME:
				return {"ok": true, "value": String(raw)}
			return {"ok": false, "message": "Mcp: '%s' expects string." % key}
		TYPE_BOOL:
			if typeof(raw) == TYPE_BOOL:
				return {"ok": true, "value": bool(raw)}
			return {"ok": false, "message": "Mcp: '%s' expects bool." % key}
		TYPE_INT:
			if typeof(raw) == TYPE_INT:
				return {"ok": true, "value": int(raw)}
			if typeof(raw) == TYPE_FLOAT and float(raw) == floor(float(raw)):
				return {"ok": true, "value": int(raw)}
			return {"ok": false, "message": "Mcp: '%s' expects int." % key}
		TYPE_FLOAT:
			if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
				return {"ok": true, "value": float(raw)}
			return {"ok": false, "message": "Mcp: '%s' expects number." % key}
		TYPE_DICTIONARY:
			if typeof(raw) == TYPE_DICTIONARY:
				return {"ok": true, "value": raw}
			return {"ok": false, "message": "Mcp: '%s' expects object." % key}
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			if typeof(raw) == TYPE_ARRAY:
				if type_code == TYPE_PACKED_STRING_ARRAY:
					var packed := PackedStringArray()
					for item in raw:
						packed.append(str(item))
					return {"ok": true, "value": packed}
				return {"ok": true, "value": raw}
			if typeof(raw) == TYPE_PACKED_STRING_ARRAY:
				return {"ok": true, "value": raw}
			return {"ok": false, "message": "Mcp: '%s' expects array." % key}
		_:
			return {"ok": false, "message": "Mcp: '%s' has unsupported type." % key}


func _zero(type_code: int) -> Variant:
	match type_code:
		TYPE_STRING, TYPE_STRING_NAME:
			return ""
		TYPE_BOOL:
			return false
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_DICTIONARY:
			return {}
		TYPE_ARRAY:
			return []
		TYPE_PACKED_STRING_ARRAY:
			return PackedStringArray()
		_:
			return null
