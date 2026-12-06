class_name ServerOnlyStrip
extends RefCounted

## Rewrites GDScript source so every @ServerOnly method body becomes a stub.
## Used by the client export plugin and by tests. Does not touch disk.


static func should_strip(features: PackedStringArray) -> bool:
	## Opt-in client packs strip. dedicated_server always keeps bodies.
	if features.has("dedicated_server"):
		return false
	return features.has("client")


static func strip_source(source: String) -> String:
	if source.find("@ServerOnly") < 0:
		return source
	var lines := source.split("\n")
	var out := PackedStringArray()
	var index := 0
	var pending_server := false
	while index < lines.size():
		var line := lines[index]
		var trimmed := line.strip_edges()
		if _is_server_only_mark(trimmed):
			pending_server = true
			out.append(line)
			index += 1
			continue
		if trimmed.begins_with("@") and not trimmed.begins_with("@warning"):
			out.append(line)
			index += 1
			continue
		if trimmed.begins_with("func ") or trimmed.begins_with("static func "):
			if pending_server:
				var block := _take_func_block(lines, index)
				out.append_array(_stub_func(block))
				index += block.size()
				pending_server = false
				continue
			pending_server = false
			out.append(line)
			index += 1
			continue
		if not trimmed.is_empty() and not trimmed.begins_with("#"):
			pending_server = false
		out.append(line)
		index += 1
	return "\n".join(out)


static func strip_bytes(source: String) -> PackedByteArray:
	return strip_source(source).to_utf8_buffer()


static func _is_server_only_mark(trimmed: String) -> bool:
	if trimmed == "@ServerOnly" or trimmed.begins_with("@ServerOnly("):
		return true
	# Attribute form used by some listings.
	return trimmed.begins_with("@ServerOnly ") or trimmed.begins_with("@ServerOnly\t")


static func _take_func_block(lines: PackedStringArray, start: int) -> PackedStringArray:
	var block := PackedStringArray()
	block.append(lines[start])
	var index := start + 1
	while index < lines.size():
		var line := lines[index]
		if _indented_or_blank(line):
			block.append(line)
			index += 1
			continue
		break
	return block


static func _indented_or_blank(line: String) -> bool:
	return line.strip_edges().is_empty() or line.begins_with("\t") or line.begins_with(" ")


static func _stub_func(block: PackedStringArray) -> PackedStringArray:
	if block.is_empty():
		return block
	var header := block[0]
	var indent := _body_indent(block)
	var stub := PackedStringArray()
	stub.append(header)
	var ret := _return_stub(header, indent)
	stub.append(ret)
	return stub


static func _body_indent(block: PackedStringArray) -> String:
	for i in range(1, block.size()):
		var line := block[i]
		if line.strip_edges().is_empty():
			continue
		if line.begins_with("\t"):
			return "\t"
		if line.begins_with(" "):
			var n := 0
			while n < line.length() and line[n] == " ":
				n += 1
			return " ".repeat(maxi(n, 1))
	return "\t"


static func _return_stub(header: String, indent: String) -> String:
	var arrow := header.rfind("->")
	if arrow < 0:
		return indent + "pass"
	var type_text := header.substr(arrow + 2).strip_edges()
	if type_text.ends_with(":"):
		type_text = type_text.substr(0, type_text.length() - 1).strip_edges()
	var lowered := type_text.to_lower()
	if type_text.is_empty() or lowered == "void":
		return indent + "pass"
	return indent + "return " + _default_for_type(type_text)


static func _default_for_type(type_text: String) -> String:
	var t := type_text.strip_edges()
	match t:
		"int":
			return "0"
		"float":
			return "0.0"
		"bool":
			return "false"
		"String", "StringName":
			return "\"\""
		"Array":
			return "[]"
		"Dictionary":
			return "{}"
		"Vector2":
			return "Vector2.ZERO"
		"Vector2i":
			return "Vector2i.ZERO"
		"Vector3":
			return "Vector3.ZERO"
		"Vector3i":
			return "Vector3i.ZERO"
		"Color":
			return "Color()"
		"Variant":
			return "null"
	if t.begins_with("Array[") or t.begins_with("Dictionary["):
		return "[]" if t.begins_with("Array") else "{}"
	return "null"
