@Component
@Eager
class_name TdUiDefaults
extends RefCounted

## Pushes TdFormat fallbacks into Ui so toast/dialog keys resolve without a
## Translation pack.

@Inject var ui: Ui
@Inject var format: TdFormat


@Ready
func arm() -> void:
	if ui == null or format == null:
		return
	var map := ui.fallbacks.duplicate()
	var from_format := format.fallbacks()
	for key in from_format:
		map[key] = from_format[key]
	ui.fallbacks = map
