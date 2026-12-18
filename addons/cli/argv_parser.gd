class_name ArgvParser
extends RefCounted

## Parses user argv against a CommandRegistry. Does not call handlers.


func parse(registry: CommandRegistry, tokens: PackedStringArray, context: CliContext = null) -> Dictionary:
	var result := {
		"ok": false,
		"show_help": false,
		"node": null,
		"exit_code": 2,
		"message": "",
		"values": {},
		"context": context,
	}
	if registry == null:
		result["message"] = "Cli: no command registry."
		return result
	var ctx := context if context != null else CliContext.new()
	ctx.tokens = tokens.duplicate()
	ctx.raw_tokens = tokens.duplicate()
	result["context"] = ctx
	if tokens.is_empty():
		result["message"] = "Cli: missing command."
		return result
	if _is_root_help(tokens):
		result["ok"] = true
		result["show_help"] = true
		result["node"] = registry.root
		result["exit_code"] = 0
		result["message"] = ""
		return result
	var resolved := registry.resolve(tokens)
	var node := resolved.get("node") as CommandNode
	var rest: PackedStringArray = resolved.get("rest", PackedStringArray())
	var consumed := int(resolved.get("consumed", 0))
	if consumed == 0 or node == null or node == registry.root:
		var name := String(tokens[0])
		result["message"] = "Cli: unknown command '%s'. Try --help." % name
		return result
	if _wants_help(rest) and ctx.help_enabled:
		result["ok"] = true
		result["show_help"] = true
		result["node"] = node
		result["exit_code"] = 0
		return result
	if not node.is_leaf():
		if rest.is_empty() or _wants_help(rest):
			result["ok"] = true
			result["show_help"] = true
			result["node"] = node
			result["exit_code"] = 0
			return result
		var shown := PackedStringArray()
		for i in range(mini(consumed + 1, tokens.size())):
			shown.append(String(tokens[i]))
		result["message"] = "Cli: unknown command '%s'. Try --help." % " ".join(shown)
		return result
	var bound := _bind_tokens(node.bind_plan, rest)
	if not bool(bound.get("ok", false)):
		result["message"] = String(bound.get("message", "Cli: bind failed."))
		return result
	result["ok"] = true
	result["node"] = node
	result["values"] = bound.get("values", {})
	result["exit_code"] = 0
	result["message"] = ""
	return result


func invoke(parsed: Dictionary, mapper: FieldMapper = null) -> CliResult:
	var outcome := CliResult.new()
	if not bool(parsed.get("ok", false)):
		outcome.code = int(parsed.get("exit_code", 2))
		outcome.message = String(parsed.get("message", ""))
		return outcome
	var context := parsed.get("context") as CliContext
	if context == null:
		context = CliContext.new()
	if bool(parsed.get("show_help", false)):
		HelpWriter.print_help(parsed.get("node") as CommandNode, context)
		outcome.code = 0
		return outcome
	var node := parsed.get("node") as CommandNode
	if node == null or not node.is_leaf():
		outcome.code = 2
		outcome.message = "Cli: not a command."
		return outcome
	var binder := CliBinder.new()
	binder.mapper = mapper
	var bound := binder.bind(node, parsed.get("values", {}), context)
	if not bool(bound.get("ok", false)):
		outcome.code = 2
		outcome.message = String(bound.get("message", "Cli: bind failed."))
		if context != null and not outcome.message.is_empty():
			context.print_err(outcome.message)
		return outcome
	var args: Array = bound.get("args", [])
	var result: Variant = null
	if node.handler.is_valid():
		result = node.handler.callv(args)
	elif node.host != null and not String(node.method).is_empty():
		result = node.host.callv(node.method, args)
	else:
		outcome.code = 2
		outcome.message = "Cli: no handler."
		return outcome
	var mapped := _map_return(result, node)
	mapped.apply_to(context)
	return mapped


func parse_and_run(registry: CommandRegistry, tokens: PackedStringArray, context: CliContext = null, mapper: FieldMapper = null) -> CliResult:
	var parsed := parse(registry, tokens, context)
	var ctx := parsed.get("context") as CliContext
	if not bool(parsed.get("ok", false)):
		var failed := CliResult.fail(int(parsed.get("exit_code", 2)), String(parsed.get("message", "")))
		if ctx != null:
			failed.apply_to(ctx)
		return failed
	return invoke(parsed, mapper)


func _map_return(result: Variant, node: CommandNode) -> CliResult:
	var outcome := CliResult.new()
	if result == null:
		outcome.code = 0
		return outcome
	if typeof(result) == TYPE_INT:
		outcome.code = int(result)
		return outcome
	if result is CliResult:
		return result as CliResult
	push_error("Cli: %s returned an unsupported value." % node.label)
	outcome.code = 2
	outcome.message = "Cli: unsupported handler return."
	return outcome


func _bind_tokens(plan: BindPlan, tokens: PackedStringArray) -> Dictionary:
	var values := {}
	if plan == null:
		if tokens.is_empty():
			return {"ok": true, "values": values}
		return {"ok": false, "message": "Cli: unexpected arguments."}
	var option_index := {}
	var positionals: Array = []
	for item in plan.slots:
		var slot: Dictionary = item
		if String(slot.get("kind", "")) == "option":
			for option_name in slot.get("names", PackedStringArray()):
				option_index[String(option_name)] = slot
		else:
			positionals.append(slot)
	var positional_values: Array = []
	var i := 0
	while i < tokens.size():
		var token := String(tokens[i])
		if token == "--":
			i += 1
			while i < tokens.size():
				positional_values.append(String(tokens[i]))
				i += 1
			break
		if token.begins_with("-"):
			var parts := _split_option(token)
			var option_name := String(parts["name"])
			var inline := String(parts["value"])
			if not option_index.has(option_name):
				return {"ok": false, "message": "Cli: unknown option '%s'." % option_name}
			var slot: Dictionary = option_index[option_name]
			var key := String(slot.get("key", ""))
			if bool(slot.get("flag", false)):
				if not inline.is_empty():
					return {"ok": false, "message": "Cli: %s takes no value." % option_name}
				values[key] = "true"
				i += 1
				continue
			var raw := inline
			if raw.is_empty():
				i += 1
				if i >= tokens.size() or String(tokens[i]).begins_with("-"):
					return {"ok": false, "message": "Cli: %s needs a value." % option_name}
				raw = String(tokens[i])
			if bool(slot.get("multi", false)):
				if not values.has(key):
					values[key] = PackedStringArray()
				var bucket: PackedStringArray = values[key]
				bucket.append(raw)
				values[key] = bucket
			else:
				if values.has(key):
					return {"ok": false, "message": "Cli: %s was given more than once." % option_name}
				values[key] = raw
			i += 1
			continue
		positional_values.append(token)
		i += 1
	var pos := 0
	for slot in positionals:
		var key := String(slot.get("key", ""))
		var min_count := int(slot.get("arity_min", 1 if bool(slot.get("required", true)) else 0))
		var max_count := int(slot.get("arity_max", 1))
		var multi := bool(slot.get("multi", false)) or max_count < 0 or max_count > 1
		if multi:
			var gathered := PackedStringArray()
			while pos < positional_values.size():
				if max_count >= 0 and gathered.size() >= max_count:
					break
				gathered.append(String(positional_values[pos]))
				pos += 1
			if gathered.size() < min_count:
				return {"ok": false, "message": "Cli: missing argument <%s>." % slot.get("name", "arg")}
			values[key] = gathered
			continue
		if pos >= positional_values.size():
			if min_count > 0:
				var fallback := String(slot.get("default", ""))
				if fallback.is_empty():
					return {"ok": false, "message": "Cli: missing argument <%s>." % slot.get("name", "arg")}
				values[key] = fallback
			elif not String(slot.get("default", "")).is_empty():
				values[key] = String(slot.get("default", ""))
			continue
		values[key] = String(positional_values[pos])
		pos += 1
	if pos < positional_values.size():
		return {"ok": false, "message": "Cli: unexpected argument '%s'." % positional_values[pos]}
	for item in plan.slots:
		var slot: Dictionary = item
		if String(slot.get("kind", "")) != "option":
			continue
		var key := String(slot.get("key", ""))
		var min_count := int(slot.get("arity_min", 0 if bool(slot.get("flag", false)) else (1 if bool(slot.get("required", false)) else 0)))
		var max_count := int(slot.get("arity_max", 0 if bool(slot.get("flag", false)) else 1))
		var names: PackedStringArray = slot.get("names", PackedStringArray())
		var shown := String(names[0]) if not names.is_empty() else String(slot.get("name", "option"))
		if bool(slot.get("multi", false)):
			var gathered: PackedStringArray = values.get(key, PackedStringArray())
			if gathered.size() < min_count:
				return {"ok": false, "message": "Cli: missing option %s." % shown}
			if max_count >= 0 and gathered.size() > max_count:
				return {"ok": false, "message": "Cli: %s expects at most %s values." % [shown, max_count]}
			values[key] = gathered
			continue
		if values.has(key):
			continue
		# Presence uses @Option.required (and shaped required). Arity "1" alone
		# does not force the flag to appear when required=false and a default exists.
		if bool(slot.get("required", false)):
			return {"ok": false, "message": "Cli: missing option %s." % shown}
		var fallback := String(slot.get("default", ""))
		if not fallback.is_empty():
			values[key] = fallback
		elif bool(slot.get("flag", false)):
			values[key] = "false"
		elif min_count > 0:
			return {"ok": false, "message": "Cli: missing option %s." % shown}
	return {"ok": true, "values": values}


func _split_option(token: String) -> Dictionary:
	var eq := token.find("=")
	if eq == -1:
		return {"name": token, "value": ""}
	return {"name": token.substr(0, eq), "value": token.substr(eq + 1)}


func _is_root_help(tokens: PackedStringArray) -> bool:
	if tokens.size() != 1:
		return false
	var token := String(tokens[0])
	return token == "--help" or token == "-h" or token == "help"


func _wants_help(tokens: PackedStringArray) -> bool:
	for token in tokens:
		var text := String(token)
		if text == "--help" or text == "-h":
			return true
	return false
