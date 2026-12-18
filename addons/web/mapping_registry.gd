class_name MappingRegistry
extends RefCounted

## Routing table. Built when controllers are published. Exact paths win over
## templates, then the row with more static segments.
var rows: Array = []
var _failed := false


func clear() -> void:
	rows.clear()
	_failed = false


func failed() -> bool:
	return _failed


func add(row: Dictionary) -> bool:
	var verb := String(row.get("verb", "")).to_upper()
	var pattern := String(row.get("pattern", ""))
	for existing in rows:
		var other: Dictionary = existing
		if String(other.get("verb", "")) == verb and String(other.get("pattern", "")) == pattern:
			push_error("Web: %s %s is already mapped by %s.%s." % [
				verb,
				pattern,
				other.get("label", "?"),
				other.get("method", "?"),
			])
			_failed = true
			return false
	row["verb"] = verb
	row["pattern"] = pattern
	row["static_count"] = _static_count(pattern)
	row["exact"] = pattern.find("{") == -1
	rows.append(row)
	return true


func match_path(verb: String, path: String) -> Dictionary:
	var wanted := verb.to_upper()
	var best: Dictionary = {}
	var best_score := -1
	var allowed: PackedStringArray = PackedStringArray()
	for item in rows:
		var row: Dictionary = item
		var vars := _match_pattern(String(row.get("pattern", "")), path)
		if vars.is_empty() and not _pattern_matches(String(row.get("pattern", "")), path):
			continue
		var row_verb := String(row.get("verb", ""))
		if not allowed.has(row_verb) and row_verb != "*":
			allowed.append(row_verb)
		if row_verb != "*" and row_verb != wanted:
			continue
		var score := int(row.get("static_count", 0))
		if bool(row.get("exact", false)):
			score += 1000
		if score > best_score:
			best_score = score
			best = row.duplicate()
			best["path_vars"] = vars
	if not best.is_empty():
		return {"row": best, "status": 200}
	if not allowed.is_empty():
		return {"status": 405, "allow": allowed}
	return {"status": 404}


func _pattern_matches(pattern: String, path: String) -> bool:
	return not _match_pattern(pattern, path).is_empty() or _same_shape(pattern, path)


func _same_shape(pattern: String, path: String) -> bool:
	var left := _segments(pattern)
	var right := _segments(path)
	if left.size() != right.size():
		return false
	for index in left.size():
		var piece := left[index]
		if piece.begins_with("{") and piece.ends_with("}"):
			continue
		if piece != right[index]:
			return false
	return true


func _match_pattern(pattern: String, path: String) -> Dictionary:
	var left := _segments(pattern)
	var right := _segments(path)
	var vars := {}
	if left.size() != right.size():
		return vars
	if left.is_empty() and right.is_empty():
		return {"/": "/"}
	for index in left.size():
		var piece := left[index]
		if piece.begins_with("{") and piece.ends_with("}") and piece.length() > 2:
			vars[piece.substr(1, piece.length() - 2)] = right[index]
			continue
		if piece != right[index]:
			return {}
	return vars


func _segments(path: String) -> PackedStringArray:
	var trimmed := path
	if trimmed.begins_with("/"):
		trimmed = trimmed.substr(1)
	if trimmed.is_empty():
		return PackedStringArray()
	return trimmed.split("/", false)


func _static_count(pattern: String) -> int:
	var count := 0
	for piece in _segments(pattern):
		if not (piece.begins_with("{") and piece.ends_with("}")):
			count += 1
	return count
