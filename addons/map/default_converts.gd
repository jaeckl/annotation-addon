class_name DefaultConverts
extends RefCounted

## Built-in converters installed at ConvertsRegistry.BUILTIN_ORDER.
## Builtin callables return {ok, value, message}. User @Converts methods
## return a raw value and the registry wraps them.


static func install(registry: ConvertsRegistry) -> void:
	if registry == null:
		return
	_scalar(registry, TYPE_INT, _to_int)
	_scalar(registry, TYPE_FLOAT, _to_float)
	_scalar(registry, TYPE_BOOL, _to_bool)
	_scalar(registry, TYPE_STRING, _as_string)
	_scalar(registry, TYPE_STRING_NAME, _to_string_name)
	registry.register({
		"id": "default_iso_date",
		"order": ConvertsRegistry.BUILTIN_ORDER,
		"source_type": TYPE_STRING,
		"target_type": TYPE_OBJECT,
		"target_class": "DateValue",
		"callable": _to_date,
		"label": "default_iso_date",
	})
	registry.register({
		"id": "default_csv_packed_string_array",
		"order": ConvertsRegistry.BUILTIN_ORDER,
		"source_type": TYPE_STRING,
		"target_type": TYPE_PACKED_STRING_ARRAY,
		"target_class": "",
		"callable": _to_packed_string_array,
		"label": "default_csv_packed_string_array",
	})
	registry.register({
		"id": "default_csv_array",
		"order": ConvertsRegistry.BUILTIN_ORDER,
		"source_type": TYPE_STRING,
		"target_type": TYPE_ARRAY,
		"target_class": "",
		"callable": _to_array,
		"label": "default_csv_array",
	})


static func _scalar(registry: ConvertsRegistry, target_type: int, callable: Callable) -> void:
	registry.register({
		"id": "",
		"order": ConvertsRegistry.BUILTIN_ORDER,
		"source_type": TYPE_STRING,
		"target_type": target_type,
		"target_class": "",
		"callable": callable,
		"label": "default_%s" % type_string(target_type),
	})


static func _ok(value: Variant) -> Dictionary:
	return {"ok": true, "value": value, "message": ""}


static func _bad(message: String, value: Variant = null) -> Dictionary:
	push_error(message)
	return {"ok": false, "value": value, "message": message}


static func _to_int(value: Variant) -> Dictionary:
	var text := String(value).strip_edges()
	if not text.is_valid_int():
		return _bad("Map: %s is not an int." % text, value)
	return _ok(text.to_int())


static func _to_float(value: Variant) -> Dictionary:
	var text := String(value).strip_edges()
	if not text.is_valid_float():
		return _bad("Map: %s is not a float." % text, value)
	return _ok(text.to_float())


static func _to_bool(value: Variant) -> Dictionary:
	var text := String(value).strip_edges().to_lower()
	if text != "true" and text != "false":
		return _bad("Map: %s is not a bool." % String(value).strip_edges(), value)
	return _ok(text == "true")


static func _as_string(value: Variant) -> Dictionary:
	## Named _as_string: Object already owns _to_string() -> String.
	return _ok(String(value))


static func _to_string_name(value: Variant) -> Dictionary:
	return _ok(StringName(String(value)))


static func _to_date(value: Variant) -> Dictionary:
	var parsed := DateValue.from_iso(String(value))
	if parsed == null:
		return _bad("Map: %s is not an ISO date." % String(value).strip_edges(), value)
	return _ok(parsed)


static func _to_packed_string_array(value: Variant) -> Dictionary:
	return _ok(PackedStringArray(_split_list(String(value))))


static func _to_array(value: Variant) -> Dictionary:
	return _ok(_split_list(String(value)))


static func _split_list(text: String) -> Array:
	## Split on any of , ; | in one pass. Trim tokens. Drop empties.
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return []
	var tokens: Array = []
	var current := ""
	for index in trimmed.length():
		var ch := trimmed.substr(index, 1)
		if ch == "," or ch == ";" or ch == "|":
			var piece := current.strip_edges()
			if not piece.is_empty():
				tokens.append(piece)
			current = ""
			continue
		current += ch
	var last := current.strip_edges()
	if not last.is_empty():
		tokens.append(last)
	return tokens
