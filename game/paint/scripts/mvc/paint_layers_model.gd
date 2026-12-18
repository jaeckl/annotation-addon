@Model
@Eager
@Component
class_name PaintLayersModel
extends RefCounted

@Property
var active_layer_id: String = ""

@Property
var active_layer_name: String = "Background"

@Property
var layer_count: int = 1

@Property
var active_opacity: float = 1.0

@Property
var active_visible: bool = true
