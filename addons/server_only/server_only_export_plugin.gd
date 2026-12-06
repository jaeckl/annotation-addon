@tool
extends EditorExportPlugin

## On exports with the "client" feature (and without dedicated_server),
## replaces @ServerOnly method bodies with stubs in the packed .gd files.


func _get_name() -> String:
	return "ServerOnlyStrip"


func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
	if not path.ends_with(".gd"):
		return
	if not ServerOnlyStrip.should_strip(features):
		return
	if not FileAccess.file_exists(path):
		return
	var source := FileAccess.get_file_as_string(path)
	if source.find("@ServerOnly") < 0:
		return
	var stripped := ServerOnlyStrip.strip_source(source)
	if stripped == source:
		return
	skip()
	add_file(path, stripped.to_utf8_buffer(), true)
