@Controller
@SceneScoped
@Component
class_name PaintStatusController
extends RefCounted

@Inject var view: PaintShellView
@Inject var model: PaintStatusModel
@Inject var document: PaintDocument
@Inject var tools: PaintToolState
@Inject var screens: ScreenHost

@Bind var status_label: Label


@Ready
func arm() -> void:
	Bindings.link(Bindings.text(status_label), model.status_line)
	_sync()
	if document != null:
		document.changed.connect(_sync)
		document.layers_changed.connect(_sync)
		document.active_layer_changed.connect(_sync)
	if tools != null:
		tools.tool_changed.connect(_sync)
		tools.brush_changed.connect(_sync)
		tools.pixel_art_changed.connect(_sync)
	screens.show(view)


@Process
func tick(_delta: float) -> void:
	_sync()


func _sync() -> void:
	if model == null:
		return
	var zoom := tools.zoom if tools != null else 1.0
	model.zoom_text = "%d%%" % int(round(zoom * 100.0))
	if document != null:
		model.size_text = "%d × %dpx" % [document.size.x, document.size.y]
		var layer := document.active_layer()
		model.layer_text = layer.name if layer != null else ""
	if tools != null:
		model.tool_text = tools.tool_name()
		var flags: PackedStringArray = []
		if tools.grid_visible:
			flags.append("grid")
		if tools.snap_enabled:
			flags.append("snap%dx" % tools.snap_cell)
		if tools.onion_visible:
			flags.append("onion")
		var flag_text := "  |  %s" % " ".join(flags) if not flags.is_empty() else ""
		model.status_line = "%s  |  %s  |  %s  |  %s%s" % [
			model.zoom_text, model.size_text, model.tool_text, model.layer_text, flag_text,
		]
	else:
		model.status_line = "%s  |  %s  |  %s  |  %s" % [
			model.zoom_text, model.size_text, model.tool_text, model.layer_text,
		]
