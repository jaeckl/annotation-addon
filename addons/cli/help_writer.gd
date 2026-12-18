class_name HelpWriter
extends RefCounted

## Renders usage from a CommandNode and its flattened bind plan.


static func render(node: CommandNode, show_hidden: bool = false) -> String:
	if node == null:
		return ""
	if node.is_leaf():
		return _leaf(node, show_hidden)
	return _group(node, show_hidden)


static func print_help(node: CommandNode, context: CliContext = null, show_hidden: bool = false) -> void:
	var text := render(node, show_hidden)
	if context != null:
		context.print_out(text)
	else:
		print(text)


static func _group(node: CommandNode, show_hidden: bool) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var title := " ".join(node.path) if not node.path.is_empty() else "Commands"
	lines.append("Usage: %s <command>" % title)
	if not node.description.is_empty():
		lines.append("")
		lines.append(node.description)
	lines.append("")
	lines.append("Commands:")
	for child in node.sorted_children():
		var item := child as CommandNode
		if item == null:
			continue
		if item.hidden and not show_hidden:
			continue
		var pad := item.name
		while pad.length() < 12:
			pad += " "
		lines.append("  %s %s" % [pad, item.description])
	if not node.epilog.is_empty():
		lines.append("")
		lines.append(node.epilog)
	return "\n".join(lines)


static func _leaf(node: CommandNode, show_hidden: bool) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var usage := node.usage.strip_edges()
	if usage.is_empty():
		usage = _usage_line(node, show_hidden)
	lines.append("Usage: %s" % usage)
	if not node.description.is_empty():
		lines.append("")
		lines.append(node.description)
	var args: Array = []
	var opts: Array = []
	if node.bind_plan != null:
		for item in node.bind_plan.slots:
			var slot: Dictionary = item
			if bool(slot.get("hidden", false)) and not show_hidden:
				continue
			if String(slot.get("kind", "")) == "argument":
				args.append(slot)
			elif String(slot.get("kind", "")) == "option":
				opts.append(slot)
	if not args.is_empty():
		lines.append("")
		lines.append("Arguments:")
		for slot in args:
			lines.append("  %s    %s" % [_arg_label(slot), String(slot.get("description", ""))])
	lines.append("")
	lines.append("Options:")
	for slot in opts:
		lines.append("  %s   %s" % [_opt_label(slot), String(slot.get("description", ""))])
	lines.append("  -h, --help    Show this help")
	if not node.epilog.is_empty():
		lines.append("")
		lines.append(node.epilog)
	return "\n".join(lines)


static func _usage_line(node: CommandNode, show_hidden: bool) -> String:
	var parts: PackedStringArray = node.path.duplicate()
	if node.bind_plan != null:
		for item in node.bind_plan.slots:
			var slot: Dictionary = item
			if bool(slot.get("hidden", false)) and not show_hidden:
				continue
			var kind := String(slot.get("kind", ""))
			if kind == "argument":
				var name := String(slot.get("name", "arg"))
				if bool(slot.get("required", true)):
					parts.append("<%s>" % name)
				else:
					parts.append("[%s]" % name)
			elif kind == "option":
				var names: PackedStringArray = slot.get("names", PackedStringArray())
				var flag := String(names[0]) if not names.is_empty() else "--opt"
				if bool(slot.get("flag", false)):
					parts.append("[%s]" % flag)
				else:
					parts.append("[%s]" % flag)
	return " ".join(parts)


static func _arg_label(slot: Dictionary) -> String:
	var name := String(slot.get("name", "arg"))
	while name.length() < 8:
		name += " "
	return name


static func _opt_label(slot: Dictionary) -> String:
	var names: PackedStringArray = slot.get("names", PackedStringArray())
	var joined := ", ".join(names) if not names.is_empty() else "--opt"
	while joined.length() < 16:
		joined += " "
	return joined
