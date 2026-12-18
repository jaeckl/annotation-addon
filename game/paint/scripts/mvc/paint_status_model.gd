@Model
@Eager
@Component
class_name PaintStatusModel
extends RefCounted

@Property
var zoom_text: String = "100%"

@Property
var size_text: String = "800 × 600px"

@Property
var tool_text: String = "Pencil"

@Property
var layer_text: String = "Background"

@Property
var status_line: String = "800 × 600px | Pencil | Background"
