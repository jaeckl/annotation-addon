class_name McpBindPlan
extends RefCounted

## Bind slots for one @McpTool method. Schema and call share this list.
var slots: Array = []
var exchange_param_index: int = -1
var param_count: int = 0
var return_type: int = TYPE_NIL
var return_class: String = ""
var return_void: bool = false


func property_names() -> PackedStringArray:
	var names := PackedStringArray()
	for item in slots:
		var slot: Dictionary = item
		names.append(String(slot.get("name", "")))
	return names
