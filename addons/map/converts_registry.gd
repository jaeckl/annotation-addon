class_name ConvertsRegistry
extends RefCounted

## Ordered queue of typed converters. Lower order runs first. Built-ins install
## at order 1000 so user @Converts for the same pair win. convert returns
## {ok, value, message}. A pinned id selects that entry and skips the open walk.


const BUILTIN_ORDER := 1000

var _entries: Array = []
var _failed := false
var _message := ""


static func with_defaults() -> ConvertsRegistry:
	var registry := ConvertsRegistry.new()
	DefaultConverts.install(registry)
	return registry


func clear() -> void:
	_entries.clear()


func entries() -> Array:
	return _entries.duplicate()


func register(entry: Dictionary) -> bool:
	_failed = false
	_message = ""
	var id := String(entry.get("id", "")).strip_edges()
	var order := int(entry.get("order", 0))
	var source_type := int(entry.get("source_type", TYPE_NIL))
	var target_type := int(entry.get("target_type", TYPE_NIL))
	var target_class := String(entry.get("target_class", ""))
	var callable: Variant = entry.get("callable", null)
	var label := String(entry.get("label", id if not id.is_empty() else "?"))
	if typeof(callable) != TYPE_CALLABLE or not (callable as Callable).is_valid():
		_error("Map: converter %s needs a callable." % label)
		return false
	if target_type == TYPE_NIL and target_class.is_empty():
		_error("Map: converter %s needs a return type." % label)
		return false
	if not id.is_empty():
		for existing in _entries:
			if String(existing.get("id", "")) == id:
				_error("Map: converter id %s is already registered." % id)
				return false
	_entries.append({
		"id": id,
		"order": order,
		"source_type": source_type,
		"target_type": target_type,
		"target_class": target_class,
		"callable": callable,
		"label": label,
	})
	_entries.sort_custom(_before)
	return true


func convert(value: Variant, target_type: int, target_class: String = "", pinned_id: String = "") -> Dictionary:
	_failed = false
	_message = ""
	var pin := pinned_id.strip_edges()
	if not pin.is_empty():
		for entry in _entries:
			if String(entry.get("id", "")) != pin:
				continue
			if not _pair_fits(entry, value, target_type, target_class):
				_error("Map: converter %s cannot fill %s from %s." % [
					pin,
					_target_label(target_type, target_class),
					type_string(typeof(value)),
				])
				return {"ok": false, "value": value, "message": _message}
			var pinned_outcome := _run(entry, value)
			if bool(pinned_outcome.get("decline", false)):
				_error("Map: converter %s returned null." % pin)
				return {"ok": false, "value": value, "message": _message}
			return pinned_outcome
		_error("Map: converter id %s is not registered." % pin)
		return {"ok": false, "value": value, "message": _message}
	if _already_typed(value, target_type, target_class):
		return {"ok": true, "value": value, "message": ""}
	var saw_pair := false
	for entry in _entries:
		if not _pair_fits(entry, value, target_type, target_class):
			continue
		saw_pair = true
		var outcome := _run(entry, value)
		if bool(outcome.get("ok", false)):
			return outcome
		# Soft decline (null from a user callable): try the next pair match so a
		# pin-capable converter does not shadow a later default for open walks.
		if bool(outcome.get("decline", false)):
			_failed = false
			_message = ""
			continue
		return outcome
	if saw_pair:
		return {"ok": false, "value": value, "message": _message}
	_error("Map: no converter for %s → %s." % [
		type_string(typeof(value)),
		_target_label(target_type, target_class),
	])
	return {"ok": false, "value": value, "message": _message}


func _run(entry: Dictionary, value: Variant) -> Dictionary:
	var result: Variant = (entry["callable"] as Callable).call(value)
	if typeof(result) == TYPE_DICTIONARY and (result as Dictionary).has("ok"):
		var outcome: Dictionary = result
		if not bool(outcome.get("ok", false)):
			var message := String(outcome.get("message", "")).strip_edges()
			if message.is_empty():
				message = "Map: converter %s failed." % String(entry.get("label", "?"))
			_failed = true
			_message = message
			if message.find("Map:") != 0:
				push_error(message)
			return {"ok": false, "value": value, "message": message}
		return {"ok": true, "value": outcome.get("value", null), "message": ""}
	# Raw null from a user @Converts method: soft decline (no push_error).
	if result == null:
		return {"ok": false, "value": value, "message": "", "decline": true}
	return {"ok": true, "value": result, "message": ""}


func _pair_fits(entry: Dictionary, value: Variant, target_type: int, target_class: String) -> bool:
	if int(entry.get("source_type", TYPE_NIL)) != typeof(value):
		return false
	var entry_target := int(entry.get("target_type", TYPE_NIL))
	var entry_class := String(entry.get("target_class", ""))
	if target_type == TYPE_OBJECT or not target_class.is_empty():
		if entry_target != TYPE_OBJECT and entry_target != TYPE_NIL:
			return false
		if entry_class.is_empty():
			return false
		return entry_class == target_class or _class_extends(entry_class, target_class)
	if entry_target != target_type:
		return false
	return entry_class.is_empty() or entry_class == target_class


func _already_typed(value: Variant, target_type: int, target_class: String) -> bool:
	if value == null:
		return target_type == TYPE_NIL or target_type == TYPE_OBJECT
	var got := typeof(value)
	if target_type == TYPE_OBJECT or not target_class.is_empty():
		if got != TYPE_OBJECT:
			return false
		if target_class.is_empty():
			return true
		var script := (value as Object).get_script() as GDScript
		if script == null:
			return (value as Object).get_class() == target_class
		var named := String(script.get_global_name())
		return named == target_class or _script_extends_name(script, target_class)
	if got == target_type:
		return true
	return target_type == TYPE_FLOAT and got == TYPE_INT


func _class_extends(candidate: String, expected: String) -> bool:
	if candidate == expected:
		return true
	var script := _global(candidate)
	if script == null:
		return false
	return _script_extends_name(script, expected)


func _script_extends_name(script: GDScript, expected: String) -> bool:
	var current := script
	while current != null:
		if String(current.get_global_name()) == expected:
			return true
		current = current.get_base_script()
	return false


func _global(global_name: String) -> GDScript:
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) != global_name:
			continue
		if String(entry.get("language", "")) != "GDScript":
			return null
		return load(String(entry.get("path", ""))) as GDScript
	return null


func _before(a: Dictionary, b: Dictionary) -> bool:
	var left := int(a.get("order", 0))
	var right := int(b.get("order", 0))
	if left != right:
		return left < right
	var left_id := String(a.get("id", ""))
	var right_id := String(b.get("id", ""))
	if left_id != right_id:
		return left_id < right_id
	return String(a.get("label", "")) < String(b.get("label", ""))


func _target_label(target_type: int, target_class: String) -> String:
	if not target_class.is_empty():
		return target_class
	return type_string(target_type)


func _error(message: String) -> void:
	if _failed:
		return
	_failed = true
	_message = message
	push_error(message)
