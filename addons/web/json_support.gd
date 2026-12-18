class_name JsonSupport
extends RefCounted

## JSON parse and media-type checks for the phase 1 body path.


static func is_json(content_type: String) -> bool:
	var media := content_type.strip_edges().to_lower()
	if media.is_empty():
		return false
	var semi := media.find(";")
	if semi != -1:
		media = media.substr(0, semi).strip_edges()
	return media == "application/json"


static func parse(bytes: PackedByteArray) -> Variant:
	var text := bytes.get_string_from_utf8()
	if text.strip_edges().is_empty():
		return null
	var parsed: Variant = JSON.parse_string(text)
	return parsed


static func error_body(status: int, error: String, message: String, path: String) -> Dictionary:
	return {
		"status": status,
		"error": error,
		"message": message,
		"path": path,
	}


static func reason(status: int) -> String:
	match status:
		200:
			return "OK"
		201:
			return "Created"
		204:
			return "No Content"
		400:
			return "Bad Request"
		403:
			return "Forbidden"
		404:
			return "Not Found"
		405:
			return "Method Not Allowed"
		406:
			return "Not Acceptable"
		413:
			return "Payload Too Large"
		415:
			return "Unsupported Media Type"
		431:
			return "Request Header Fields Too Large"
		500:
			return "Internal Server Error"
		501:
			return "Not Implemented"
		_:
			return "Error"
