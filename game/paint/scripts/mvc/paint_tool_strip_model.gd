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

@Property
var grid_visible: bool = false

@Property
var snap_enabled: bool = false

@Property
var snap_cell: int = 1

@Property
var zoom_level: int = 1

@Property
var onion_visible: bool = false

@Property
var palette_lock: bool = false
