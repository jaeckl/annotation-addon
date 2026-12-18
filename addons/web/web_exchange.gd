class_name WebExchange
extends RefCounted

## Request and response for one call. Filters may store attributes and abort.
var request: WebRequest
var response: WebResponse
var aborted: bool = false
var _attributes: Dictionary = {}


func _init() -> void:
	request = WebRequest.new()
	response = WebResponse.new()


func attribute(name: String, value: Variant = null) -> Variant:
	if value != null or not _attributes.has(name):
		if value != null:
			_attributes[name] = value
		return _attributes.get(name, null)
	return _attributes.get(name, null)


func set_attribute(name: String, value: Variant) -> void:
	_attributes[name] = value
