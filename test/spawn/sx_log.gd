@Component
class_name SxLog
extends RefCounted

var lines: Array = []


func add(line: String) -> void:
	lines.append(line)