@tool
extends EditorPlugin

## Registers the client-export stripper. AuthorityAspect is a normal
## @Component and loads through discovery.

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = preload("res://addons/server_only/server_only_export_plugin.gd").new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	if _export != null:
		remove_export_plugin(_export)
	_export = null
