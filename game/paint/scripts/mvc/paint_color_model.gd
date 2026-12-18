@Model
@Eager
@Component
class_name PaintColorModel
extends RefCounted

@Property
var color1: Color = Color.BLACK

@Property
var color2: Color = Color.WHITE

@Property
var edit_color1: bool = true

@Property
var status_hex: String = "#000000"
