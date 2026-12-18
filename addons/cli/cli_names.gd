class_name CliNames
extends RefCounted

## Shared naming helpers for command paths and option defaults.


static func split_path(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var raw := text.strip_edges()
	if raw.is_empty():
		return out
	var normalized := raw.replace("/", " ")
	for piece in normalized.split(" ", false):
		var segment := String(piece).strip_edges()
		if segment.is_empty():
			continue
		out.append(segment)
	return out


static func kebab_case(text: String) -> String:
	var raw := text.strip_edges()
	if raw.is_empty():
		return ""
	var out := ""
	for i in raw.length():
		var ch := raw.substr(i, 1)
		if ch == "_" or ch == " ":
			if not out.is_empty() and not out.ends_with("-"):
				out += "-"
			continue
		var lower := ch.to_lower()
		var is_upper := ch != lower
		if is_upper and i > 0 and not out.ends_with("-"):
			out += "-"
		out += lower
	while out.find("--") != -1:
		out = out.replace("--", "-")
	return out.trim_prefix("-").trim_suffix("-")


static func default_option_names(member_name: String) -> PackedStringArray:
	var kebab := kebab_case(member_name)
	if kebab.is_empty():
		return PackedStringArray()
	return PackedStringArray(["--" + kebab])
