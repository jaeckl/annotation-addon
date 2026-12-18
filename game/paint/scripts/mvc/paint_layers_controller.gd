@Controller
@SceneScoped
@Component
class_name PaintLayersController
extends RefCounted

## Layers dock: eye, name, opacity, reorder, active target.

@Inject var view: PaintShellView
@Inject var model: PaintLayersModel
@Inject var document: PaintDocument
@Inject var undo: PaintUndoStack
@Inject var screens: ScreenHost

@Bind var layer_tree: Tree
@Bind var add_layer_button: Button
@Bind var remove_layer_button: Button
@Bind var opacity_slider: HSlider
@Bind var layer_up_button: Button
@Bind var layer_down_button: Button

var _tree_root: TreeItem
var _suppress: bool = false


@Ready
func arm() -> void:
	if layer_tree != null:
		layer_tree.columns = 2
		layer_tree.set_column_title(0, "Layer")
		layer_tree.set_column_title(1, "")
		layer_tree.set_column_expand(0, true)
		layer_tree.hide_root = true
		layer_tree.item_selected.connect(_on_select)
		layer_tree.item_edited.connect(_on_edited)
		layer_tree.button_clicked.connect(_on_button)
	Bindings.on(add_layer_button.pressed).to(_add)
	Bindings.on(remove_layer_button.pressed).to(_remove)
	Bindings.on(layer_up_button.pressed).to(_move_up)
	Bindings.on(layer_down_button.pressed).to(_move_down)
	if opacity_slider != null:
		opacity_slider.min_value = 0.0
		opacity_slider.max_value = 1.0
		opacity_slider.step = 0.01
		opacity_slider.value_changed.connect(_on_opacity)
	_rebuild()
	if document != null:
		document.layers_changed.connect(_rebuild)
		document.active_layer_changed.connect(_rebuild)
	screens.show(view)


func _add() -> void:
	if document == null:
		return
	var before := document.snapshot_layers()
	var before_active := document.active_layer_id
	var id := document.add_layer("Layer %d" % (document.layers.size() + 1))
	if undo != null:
		var cmd := PaintCommand.LayersStructureCommand.new()
		cmd.before_layers = before
		cmd.after_layers = document.snapshot_layers()
		cmd.before_active = before_active
		cmd.after_active = id
		cmd.size = document.size
		undo.push_already_done(cmd)


func _remove() -> void:
	if document == null:
		return
	var before := document.snapshot_layers()
	var before_active := document.active_layer_id
	if not document.remove_layer(document.active_layer_id):
		return
	if undo != null:
		var cmd := PaintCommand.LayersStructureCommand.new()
		cmd.before_layers = before
		cmd.after_layers = document.snapshot_layers()
		cmd.before_active = before_active
		cmd.after_active = document.active_layer_id
		cmd.size = document.size
		undo.push_already_done(cmd)


func _move_up() -> void:
	_reorder(1)


func _move_down() -> void:
	_reorder(-1)


func _reorder(delta: int) -> void:
	if document == null:
		return
	var idx := document.layer_index(document.active_layer_id)
	if idx < 0:
		return
	var before := document.snapshot_layers()
	var before_active := document.active_layer_id
	if not document.reorder_layer(document.active_layer_id, idx + delta):
		return
	if undo != null:
		var cmd := PaintCommand.LayersStructureCommand.new()
		cmd.before_layers = before
		cmd.after_layers = document.snapshot_layers()
		cmd.before_active = before_active
		cmd.after_active = document.active_layer_id
		cmd.size = document.size
		undo.push_already_done(cmd)


func _on_opacity(value: float) -> void:
	if _suppress or document == null:
		return
	document.set_layer_opacity(document.active_layer_id, value)
	_sync_model()


func _on_select() -> void:
	if _suppress or layer_tree == null or document == null:
		return
	var item := layer_tree.get_selected()
	if item == null:
		return
	var id := String(item.get_metadata(0))
	document.set_active_layer(id)
	_sync_model()


func _on_edited() -> void:
	if _suppress or layer_tree == null or document == null:
		return
	var item := layer_tree.get_edited()
	if item == null:
		return
	document.set_layer_name(String(item.get_metadata(0)), item.get_text(0))
	_sync_model()


func _on_button(item: TreeItem, _column: int, id: int, _mouse: int) -> void:
	if item == null or document == null:
		return
	var layer_id := String(item.get_metadata(0))
	if id == 0:
		var layer := document.layer_by_id(layer_id)
		if layer != null:
			document.set_layer_visible(layer_id, not layer.visible)


func _rebuild() -> void:
	if layer_tree == null or document == null:
		return
	_suppress = true
	layer_tree.clear()
	_tree_root = layer_tree.create_item()
	# Top of tree = top of stack (last layer).
	for i in range(document.layers.size() - 1, -1, -1):
		var layer: PaintLayer = document.layers[i]
		var item := layer_tree.create_item(_tree_root)
		item.set_text(0, layer.name)
		item.set_editable(0, true)
		item.set_metadata(0, layer.id)
		item.add_button(1, null, 0, false, "Toggle visibility")
		item.set_text(1, "On" if layer.visible else "Off")
		if layer.id == document.active_layer_id:
			item.select(0)
	_sync_model()
	_suppress = false


func _sync_model() -> void:
	if model == null or document == null:
		return
	var layer := document.active_layer()
	model.active_layer_id = document.active_layer_id
	model.layer_count = document.layers.size()
	if layer != null:
		model.active_layer_name = layer.name
		model.active_opacity = layer.opacity
		model.active_visible = layer.visible
		if opacity_slider != null and not is_equal_approx(opacity_slider.value, layer.opacity):
			_suppress = true
			opacity_slider.value = layer.opacity
			_suppress = false
