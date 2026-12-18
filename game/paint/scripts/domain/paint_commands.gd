class_name PaintCommand
extends RefCounted

## Undoable document mutation. v1 uses full layer image snapshots.


func do_cmd(_doc: PaintDocument) -> void:
	pass


func undo_cmd(_doc: PaintDocument) -> void:
	pass


class LayerImageCommand:
	extends PaintCommand

	var layer_id: String = ""
	var before: Image
	var after: Image

	func _init(p_layer_id: String = "", p_before: Image = null, p_after: Image = null) -> void:
		layer_id = p_layer_id
		before = p_before.duplicate() if p_before != null else null
		after = p_after.duplicate() if p_after != null else null

	func do_cmd(doc: PaintDocument) -> void:
		_apply(doc, after)

	func undo_cmd(doc: PaintDocument) -> void:
		_apply(doc, before)

	func _apply(doc: PaintDocument, pixels: Image) -> void:
		var layer := doc.layer_by_id(layer_id)
		if layer == null or pixels == null:
			return
		layer.image = pixels.duplicate()
		doc.mark_dirty()


class LayersStructureCommand:
	extends PaintCommand

	var before_layers: Array = []
	var after_layers: Array = []
	var before_active: String = ""
	var after_active: String = ""
	var size: Vector2i = Vector2i.ZERO

	func do_cmd(doc: PaintDocument) -> void:
		doc.replace_layers(after_layers, after_active, size)

	func undo_cmd(doc: PaintDocument) -> void:
		doc.replace_layers(before_layers, before_active, size)
