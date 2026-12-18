@Component
@Eager
class_name PaintUndoStack
extends RefCounted

## Command stack with max depth from PaintSettings.

signal stack_changed

@Inject var document: PaintDocument
@Inject var settings: PaintSettings

var _undo: Array = []
var _redo: Array = []


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


func push(cmd: PaintCommand) -> void:
	if cmd == null or document == null:
		return
	cmd.do_cmd(document)
	_undo.append(cmd)
	_redo.clear()
	_trim()
	stack_changed.emit()


func push_already_done(cmd: PaintCommand) -> void:
	## Stroke already applied to the layer; only record for undo.
	if cmd == null:
		return
	_undo.append(cmd)
	_redo.clear()
	_trim()
	stack_changed.emit()


func undo() -> bool:
	if not can_undo() or document == null:
		return false
	var cmd: PaintCommand = _undo.pop_back()
	cmd.undo_cmd(document)
	_redo.append(cmd)
	stack_changed.emit()
	return true


func redo() -> bool:
	if not can_redo() or document == null:
		return false
	var cmd: PaintCommand = _redo.pop_back()
	cmd.do_cmd(document)
	_undo.append(cmd)
	stack_changed.emit()
	return true


func clear() -> void:
	_undo.clear()
	_redo.clear()
	stack_changed.emit()


func _trim() -> void:
	var max_n := 32
	if settings != null:
		max_n = settings.max_undo
	while _undo.size() > max_n:
		_undo.remove_at(0)
