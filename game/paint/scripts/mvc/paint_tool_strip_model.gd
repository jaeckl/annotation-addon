@Model
@Eager
@Component
class_name PaintToolStripModel
extends RefCounted

@Property
var tool_name: String = "Pencil"

@Property
var brush_size: int = 3

@Property
var brush_id: String = "round"

@Property
var shape_kind: String = "rect"

@Property
var outline_solid: bool = true

@Property
var fill_solid: bool = false
