class_name BindPlan
extends RefCounted

## Flat bind slots for one leaf. Style A points at method parameters. Style B
## points at DTO fields. Help and parse share this list.
const STYLE_A := "a"
const STYLE_B := "b"

var style: String = STYLE_A
var slots: Array = []
var dto_script: GDScript = null
var dto_param_index: int = -1
var context_param_index: int = -1
var param_count: int = 0
var return_void: bool = false
var return_type: int = TYPE_NIL
var return_class: String = ""


func slot_keys() -> PackedStringArray:
	var keys := PackedStringArray()
	for item in slots:
		var slot: Dictionary = item
		keys.append(String(slot.get("key", "")))
	return keys
