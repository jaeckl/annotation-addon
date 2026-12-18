class_name CliArity
extends RefCounted

## Parses option/argument arity strings used by @Option and @Argument.
## Supported: "0", "1", "0..1", "1..*", "0..*", "*".


static func parse(text: String) -> Dictionary:
	var raw := text.strip_edges()
	if raw.is_empty():
		raw = "1"
	match raw:
		"0":
			return {"ok": true, "min": 0, "max": 0, "flag": true, "multi": false}
		"1":
			return {"ok": true, "min": 1, "max": 1, "flag": false, "multi": false}
		"0..1":
			return {"ok": true, "min": 0, "max": 1, "flag": false, "multi": false}
		"1..*", "*":
			return {"ok": true, "min": 1, "max": -1, "flag": false, "multi": true}
		"0..*":
			return {"ok": true, "min": 0, "max": -1, "flag": false, "multi": true}
		_:
			return {"ok": false, "min": 1, "max": 1, "flag": false, "multi": false, "message": "Cli: unsupported arity '%s'." % raw}


static func describe(min_count: int, max_count: int) -> String:
	if max_count == 0:
		return "0"
	if min_count == 1 and max_count == 1:
		return "1"
	if min_count == 0 and max_count == 1:
		return "0..1"
	if min_count == 1 and max_count < 0:
		return "1..*"
	if min_count == 0 and max_count < 0:
		return "0..*"
	return "%s..%s" % [min_count, max_count if max_count >= 0 else "*"]
