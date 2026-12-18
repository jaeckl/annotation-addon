class_name PaintLayer
extends RefCounted

## One RGBA8 content layer. Canvas background is compositor-only (not a layer).

var id: String = ""
var name: String = "Layer"
var visible: bool = true
var opacity: float = 1.0
var image: Image


func duplicate_pixels() -> Image:
	if image == null:
		return null
	return image.duplicate()


func snapshot() -> Dictionary:
	return {
		"id": id,
		"name": name,
		"visible": visible,
		"opacity": opacity,
		"image": duplicate_pixels(),
	}


static func from_snapshot(data: Dictionary) -> PaintLayer:
	var layer := PaintLayer.new()
	layer.id = String(data.get("id", ""))
	layer.name = String(data.get("name", "Layer"))
	layer.visible = bool(data.get("visible", true))
	layer.opacity = float(data.get("opacity", 1.0))
	var pixels: Variant = data.get("image", null)
	if pixels is Image:
		layer.image = (pixels as Image).duplicate()
	return layer
