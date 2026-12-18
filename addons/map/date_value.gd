class_name DateValue
extends RefCounted

## Calendar date with optional clock fields. Built-in string→date fills this
## from ISO-8601. from_iso returns null when the text is not a date.
var year: int = 0
var month: int = 0
var day: int = 0
var hour: int = 0
var minute: int = 0
var second: int = 0


static func from_iso(text: String) -> DateValue:
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return null
	if trimmed.ends_with("Z") or trimmed.ends_with("z"):
		trimmed = trimmed.substr(0, trimmed.length() - 1)
	var plus := trimmed.rfind("+")
	if plus > 10:
		trimmed = trimmed.substr(0, plus)
	var date_part := trimmed
	var time_part := ""
	var tee := trimmed.find("T")
	if tee < 0:
		tee = trimmed.find("t")
	if tee >= 0:
		date_part = trimmed.substr(0, tee)
		time_part = trimmed.substr(tee + 1)
	var date_bits := date_part.split("-", false)
	if date_bits.size() != 3:
		return null
	if not date_bits[0].is_valid_int() or not date_bits[1].is_valid_int() or not date_bits[2].is_valid_int():
		return null
	var value := DateValue.new()
	value.year = int(date_bits[0])
	value.month = int(date_bits[1])
	value.day = int(date_bits[2])
	if value.month < 1 or value.month > 12 or value.day < 1 or value.day > 31:
		return null
	if time_part.is_empty():
		return value
	# Drop fractional seconds.
	var dot := time_part.find(".")
	if dot >= 0:
		time_part = time_part.substr(0, dot)
	var time_bits := time_part.split(":", false)
	if time_bits.size() < 2 or time_bits.size() > 3:
		return null
	if not time_bits[0].is_valid_int() or not time_bits[1].is_valid_int():
		return null
	value.hour = int(time_bits[0])
	value.minute = int(time_bits[1])
	if time_bits.size() == 3:
		if not time_bits[2].is_valid_int():
			return null
		value.second = int(time_bits[2])
	if value.hour > 23 or value.minute > 59 or value.second > 59:
		return null
	return value


static func from_slash(text: String) -> DateValue:
	## MM/DD/YYYY helper for custom @Converts demos; not a built-in default.
	var trimmed := text.strip_edges()
	var bits := trimmed.split("/", false)
	if bits.size() != 3:
		return null
	if not bits[0].is_valid_int() or not bits[1].is_valid_int() or not bits[2].is_valid_int():
		return null
	var value := DateValue.new()
	value.month = int(bits[0])
	value.day = int(bits[1])
	value.year = int(bits[2])
	if value.month < 1 or value.month > 12 or value.day < 1 or value.day > 31:
		return null
	return value


func to_iso_date() -> String:
	return "%04d-%02d-%02d" % [year, month, day]


func to_iso_datetime() -> String:
	return "%04d-%02d-%02dT%02d:%02d:%02d" % [year, month, day, hour, minute, second]
