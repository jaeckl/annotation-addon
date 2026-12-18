@Component
@Eager
class_name PaintDocument
extends RefCounted

## App-scoped single canvas (P3). Layers bottom → top. Eraser clears alpha (P2).

signal changed
signal layers_changed
signal active_layer_changed

@Inject var settings: PaintSettings

var size: Vector2i = Vector2i(800, 600)
var canvas_bg: Color = Color.WHITE
var layers: Array[PaintLayer] = []
var active_layer_id: String = ""

var _next_id: int = 1
var _dirty: bool = true


@Ready
func boot() -> void:
	if settings != null:
		size = settings.size()
	if layers.is_empty():
		_add_layer_internal("Background", true)
	mark_dirty()


func mark_dirty() -> void:
	_dirty = true
	changed.emit()


func consume_dirty() -> bool:
	var was := _dirty
	_dirty = false
	return was


func active_layer() -> PaintLayer:
	return layer_by_id(active_layer_id)


func layer_by_id(layer_id: String) -> PaintLayer:
	for layer in layers:
		if layer.id == layer_id:
			return layer
	return null


func layer_index(layer_id: String) -> int:
	for i in layers.size():
		if layers[i].id == layer_id:
			return i
	return -1


func add_layer(layer_name: String = "Layer") -> String:
	var id := _add_layer_internal(layer_name, true)
	layers_changed.emit()
	mark_dirty()
	return id


func remove_layer(layer_id: String) -> bool:
	if layers.size() <= 1:
		return false
	var idx := layer_index(layer_id)
	if idx < 0:
		return false
	layers.remove_at(idx)
	if active_layer_id == layer_id:
		active_layer_id = layers[mini(idx, layers.size() - 1)].id
		active_layer_changed.emit()
	layers_changed.emit()
	mark_dirty()
	return true


func set_active_layer(layer_id: String) -> bool:
	if layer_by_id(layer_id) == null:
		return false
	if active_layer_id == layer_id:
		return true
	active_layer_id = layer_id
	active_layer_changed.emit()
	layers_changed.emit()
	return true


func set_layer_visible(layer_id: String, visible: bool) -> bool:
	var layer := layer_by_id(layer_id)
	if layer == null:
		return false
	layer.visible = visible
	layers_changed.emit()
	mark_dirty()
	return true


func set_layer_opacity(layer_id: String, opacity: float) -> bool:
	var layer := layer_by_id(layer_id)
	if layer == null:
		return false
	layer.opacity = clampf(opacity, 0.0, 1.0)
	layers_changed.emit()
	mark_dirty()
	return true


func set_layer_name(layer_id: String, layer_name: String) -> bool:
	var layer := layer_by_id(layer_id)
	if layer == null:
		return false
	layer.name = layer_name
	layers_changed.emit()
	return true


func reorder_layer(layer_id: String, new_index: int) -> bool:
	var idx := layer_index(layer_id)
	if idx < 0:
		return false
	new_index = clampi(new_index, 0, layers.size() - 1)
	if new_index == idx:
		return true
	var layer: PaintLayer = layers[idx]
	layers.remove_at(idx)
	layers.insert(new_index, layer)
	layers_changed.emit()
	mark_dirty()
	return true


func new_document(width: int = -1, height: int = -1) -> void:
	if width > 0 and height > 0:
		size = Vector2i(width, height)
	elif settings != null:
		size = settings.size()
	layers.clear()
	_next_id = 1
	_add_layer_internal("Background", true)
	layers_changed.emit()
	active_layer_changed.emit()
	mark_dirty()


func replace_layers(new_layers: Array, new_active: String, new_size: Vector2i = Vector2i.ZERO) -> void:
	layers.clear()
	for item in new_layers:
		if item is PaintLayer:
			layers.append(item as PaintLayer)
		elif item is Dictionary:
			layers.append(PaintLayer.from_snapshot(item as Dictionary))
	if new_size != Vector2i.ZERO:
		size = new_size
	if layers.is_empty():
		_add_layer_internal("Background", true)
	elif layer_by_id(new_active) != null:
		active_layer_id = new_active
	else:
		active_layer_id = layers[layers.size() - 1].id
	layers_changed.emit()
	active_layer_changed.emit()
	mark_dirty()


func snapshot_layers() -> Array:
	var out: Array = []
	for layer in layers:
		out.append(layer.snapshot())
	return out


func _add_layer_internal(layer_name: String, make_active: bool) -> String:
	var layer := PaintLayer.new()
	layer.id = "L%d" % _next_id
	_next_id += 1
	layer.name = layer_name
	layer.visible = true
	layer.opacity = 1.0
	layer.image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	layer.image.fill(Color(0, 0, 0, 0))
	layers.append(layer)
	if make_active or active_layer_id.is_empty():
		active_layer_id = layer.id
		active_layer_changed.emit()
	return layer.id
