@Component
@Eager
class_name PaintCompositor
extends RefCounted

## Flattens visible layers over canvas_bg for display, picker (P7), and PNG save (P5).

@Inject var document: PaintDocument
@Inject var settings: PaintSettings

var texture: ImageTexture
var _flat: Image


@Ready
func boot() -> void:
	_ensure_buffers()
	if document != null:
		document.changed.connect(_on_document_changed)
	recomposite()


func get_composited() -> Image:
	if document != null and document.consume_dirty():
		recomposite()
	elif _flat == null:
		recomposite()
	return _flat


func get_texture() -> ImageTexture:
	get_composited()
	return texture


func sample(x: int, y: int) -> Color:
	var img := get_composited()
	if img == null:
		return Color.TRANSPARENT
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return Color.TRANSPARENT
	return img.get_pixel(x, y)


func save_png(path: String) -> Error:
	var img := get_composited()
	if img == null:
		return ERR_INVALID_DATA
	return img.save_png(path)


## Merged composite PNG bytes (visible layers over canvas_bg). One render path.
func export_png_bytes() -> PackedByteArray:
	var img := get_composited()
	if img == null:
		return PackedByteArray()
	return img.save_png_to_buffer()


## JSON-friendly export: { ok, width, height, mime, png_base64 }.
func export_png() -> Dictionary:
	var img := get_composited()
	if img == null:
		return {"ok": false, "error": "no image"}
	var bytes := img.save_png_to_buffer()
	if bytes.is_empty():
		return {"ok": false, "error": "encode failed"}
	return {
		"ok": true,
		"width": img.get_width(),
		"height": img.get_height(),
		"mime": "image/png",
		"png_base64": Marshalls.raw_to_base64(bytes),
	}


func recomposite() -> void:
	_ensure_buffers()
	if document == null or _flat == null:
		return
	var w := document.size.x
	var h := document.size.y
	if _flat.get_width() != w or _flat.get_height() != h:
		_flat = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_flat.fill(document.canvas_bg)
	for layer in document.layers:
		if layer == null or not layer.visible or layer.image == null:
			continue
		_blend_layer(_flat, layer.image, layer.opacity)
	if texture == null:
		texture = ImageTexture.create_from_image(_flat)
	else:
		texture.set_image(_flat)


func _on_document_changed() -> void:
	recomposite()


func _ensure_buffers() -> void:
	if document == null:
		return
	var w := document.size.x
	var h := document.size.y
	if _flat == null or _flat.get_width() != w or _flat.get_height() != h:
		_flat = Image.create(w, h, false, Image.FORMAT_RGBA8)
		_flat.fill(Color.WHITE)
	if texture == null and _flat != null:
		texture = ImageTexture.create_from_image(_flat)


func _blend_layer(dst: Image, src: Image, opacity: float) -> void:
	var w := mini(dst.get_width(), src.get_width())
	var h := mini(dst.get_height(), src.get_height())
	for y in h:
		for x in w:
			var over := src.get_pixel(x, y)
			if over.a <= 0.0:
				continue
			over.a *= opacity
			if over.a <= 0.0:
				continue
			var under := dst.get_pixel(x, y)
			dst.set_pixel(x, y, under.blend(over))
