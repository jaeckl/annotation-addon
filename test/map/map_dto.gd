class_name MapDto
extends RefCounted

var title: String = ""
var seats: int = 0
var active: bool = false
var starts_at: DateValue
var tags: PackedStringArray = PackedStringArray()
var labels: Array = []
var nested: MapNested
