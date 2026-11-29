class_name FormatRuntime
extends RefCounted

## Pure presentation formatting. Resolves a translation key (or mark template /
## fallback map) then applies Godot `%` with ordered args. Not AOP — callers
## (MVC weaver later, or app formatters now) decide when to run.


static func format(key: String, args: Array, fallbacks: Dictionary = {}, template: String = "") -> String:
	var text := _template(key, fallbacks, template)
	if args.is_empty() or text.find("%") < 0:
		return text
	return text % args


static func apply(host: Object, mark: Formatted, fallbacks: Dictionary = {}) -> String:
	if host == null or mark == null:
		return ""
	return format(mark.key, args_from(host, mark), fallbacks, mark.template)


static func args_from(host: Object, mark: Formatted) -> Array:
	var args: Array = []
	if host == null or mark == null:
		return args
	for item in mark.sources():
		var ref := item as MemberRef
		if ref == null:
			continue
		if ref.kind != MemberRef.KIND_PROPERTY:
			push_error("Format: %s is not a property." % ref.as_string())
			continue
		args.append(host.get(ref.member_name))
	return args


static func _template(key: String, fallbacks: Dictionary, template: String) -> String:
	if not key.is_empty():
		var translated := TranslationServer.translate(key)
		if translated != key and not translated.is_empty():
			return translated
	if not template.is_empty():
		return template
	if not key.is_empty() and fallbacks.has(key):
		return String(fallbacks[key])
	if not key.is_empty():
		return key
	return template
