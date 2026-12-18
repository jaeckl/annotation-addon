class_name MultipartSupport
extends RefCounted

## Parses multipart/form-data bodies into fields and file parts.


static func is_multipart(content_type: String) -> bool:
	var media := _media(content_type)
	return media == "multipart/form-data"


static func boundary_of(content_type: String) -> String:
	var raw := content_type.strip_edges()
	var lower := raw.to_lower()
	var marker := "boundary="
	var at := lower.find(marker)
	if at == -1:
		return ""
	var value := raw.substr(at + marker.length()).strip_edges()
	if value.begins_with("\"") and value.ends_with("\"") and value.length() >= 2:
		value = value.substr(1, value.length() - 2)
	var semi := value.find(";")
	if semi != -1:
		value = value.substr(0, semi).strip_edges()
	return value


static func parse(body: PackedByteArray, content_type: String) -> Dictionary:
	var boundary := boundary_of(content_type)
	if boundary.is_empty():
		return {}
	return parse_boundary(body, boundary)


static func parse_boundary(body: PackedByteArray, boundary: String) -> Dictionary:
	var fields := {}
	var files := {}
	if body.is_empty() or boundary.is_empty():
		return {"fields": fields, "files": files}
	var text := body.get_string_from_utf8()
	var delimiter := "--" + boundary
	var chunks := text.split(delimiter, false)
	for chunk in chunks:
		var part := String(chunk)
		if part.begins_with("--"):
			continue
		if part.begins_with("\r\n"):
			part = part.substr(2)
		elif part.begins_with("\n"):
			part = part.substr(1)
		if part.ends_with("\r\n"):
			part = part.substr(0, part.length() - 2)
		elif part.ends_with("\n"):
			part = part.substr(0, part.length() - 1)
		if part.is_empty():
			continue
		var header_end := part.find("\r\n\r\n")
		var sep_len := 4
		if header_end == -1:
			header_end = part.find("\n\n")
			sep_len = 2
		if header_end == -1:
			continue
		var head := part.substr(0, header_end)
		var payload := part.substr(header_end + sep_len)
		if payload.ends_with("\r\n"):
			payload = payload.substr(0, payload.length() - 2)
		elif payload.ends_with("\n"):
			payload = payload.substr(0, payload.length() - 1)
		var headers := _headers(head)
		var disposition := String(headers.get("content-disposition", ""))
		var name := _disposition_value(disposition, "name")
		if name.is_empty():
			continue
		var filename := _disposition_value(disposition, "filename")
		if filename.is_empty():
			fields[name] = payload
		else:
			files[name] = {
				"filename": filename,
				"content_type": String(headers.get("content-type", "application/octet-stream")),
				"bytes": payload.to_utf8_buffer(),
				"text": payload,
			}
	return {"fields": fields, "files": files}


static func _headers(head: String) -> Dictionary:
	var headers := {}
	for line in head.split("\n", false):
		var text := String(line).strip_edges()
		if text.ends_with("\r"):
			text = text.substr(0, text.length() - 1)
		var colon := text.find(":")
		if colon <= 0:
			continue
		headers[text.substr(0, colon).strip_edges().to_lower()] = text.substr(colon + 1).strip_edges()
	return headers


static func _disposition_value(disposition: String, key: String) -> String:
	var lower := disposition.to_lower()
	var needle := key.to_lower() + "="
	var at := lower.find(needle)
	if at == -1:
		return ""
	var value := disposition.substr(at + needle.length()).strip_edges()
	if value.begins_with("\""):
		var end := value.find("\"", 1)
		if end == -1:
			return value.substr(1)
		return value.substr(1, end - 1)
	var cut := value.find(";")
	if cut != -1:
		value = value.substr(0, cut)
	return value.strip_edges()


static func _media(content_type: String) -> String:
	var media := content_type.strip_edges().to_lower()
	var semi := media.find(";")
	if semi != -1:
		media = media.substr(0, semi).strip_edges()
	return media
