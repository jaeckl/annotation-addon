class_name WebRequest
extends RefCounted

## One HTTP request. Header keys are lower-case. path_vars is filled after a match.
var method: String = ""
var path: String = ""
var query: Dictionary = {}
var headers: Dictionary = {}
var body: PackedByteArray = PackedByteArray()
var content_type: String = ""
var path_vars: Dictionary = {}
var remote_address: String = ""


func header(name: String) -> String:
	return String(headers.get(name.strip_edges().to_lower(), ""))
