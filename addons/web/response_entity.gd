class_name ResponseEntity
extends RefCounted

## Handler return that sets status, body, and headers. Wins over @ResponseStatus.
var status: int = 200
var body: Variant = null
var headers: Dictionary = {}


static func ok(value: Variant = null) -> ResponseEntity:
	return status_of(200, value)


static func created(value: Variant = null) -> ResponseEntity:
	return status_of(201, value)


static func no_content() -> ResponseEntity:
	return status_of(204, null)


static func status_of(code: int, value: Variant = null) -> ResponseEntity:
	var entity := ResponseEntity.new()
	entity.status = code
	entity.body = value
	return entity


func header(name: String, value: String) -> ResponseEntity:
	headers[name.strip_edges().to_lower()] = value
	return self
