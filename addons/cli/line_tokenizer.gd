class_name LineTokenizer
extends RefCounted

## Splits a console line into argv-like tokens. Supports double/single quotes
## and backslash escapes. Empty or whitespace-only lines yield no tokens.


static func tokenize(line: String) -> PackedStringArray:
	var parsed := parse(line)
	return parsed.get("tokens", PackedStringArray())


static func parse(line: String) -> Dictionary:
	var tokens := PackedStringArray()
	if line == null:
		return {"ok": true, "tokens": tokens, "message": ""}
	var text := String(line)
	var i := 0
	var n := text.length()
	while i < n:
		while i < n and _is_space(text.unicode_at(i)):
			i += 1
		if i >= n:
			break
		var built := ""
		var in_double := false
		var in_single := false
		while i < n:
			var ch := text.unicode_at(i)
			if not in_double and not in_single and _is_space(ch):
				break
			if ch == 92:  # backslash
				i += 1
				if i >= n:
					return {
						"ok": false,
						"tokens": PackedStringArray(),
						"message": "Cli: trailing backslash in console line.",
					}
				built += String.chr(text.unicode_at(i))
				i += 1
				continue
			if ch == 34 and not in_single:  # "
				in_double = not in_double
				i += 1
				continue
			if ch == 39 and not in_double:  # '
				in_single = not in_single
				i += 1
				continue
			built += String.chr(ch)
			i += 1
		if in_double or in_single:
			return {
				"ok": false,
				"tokens": PackedStringArray(),
				"message": "Cli: unclosed quote in console line.",
			}
		tokens.append(built)
	return {"ok": true, "tokens": tokens, "message": ""}


static func _is_space(code: int) -> bool:
	return code == 32 or code == 9 or code == 10 or code == 13
