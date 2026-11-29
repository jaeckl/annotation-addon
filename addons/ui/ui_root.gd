class_name UiRoot
extends CanvasLayer

## App-scoped host for toast / banner / dialog widgets. Stays above game
## scenes and keeps PROCESS_MODE_ALWAYS so pause still shows chrome.
## Published by UiConfig unless a game product already exists.

const LAYER := 100

## Optional PackedScene overrides. Empty → default script widgets.
var toast_scene: PackedScene
var banner_scene: PackedScene
var dialog_scene: PackedScene

var _groups: Dictionary = {}
var _toasts: Array = []
var _banner: Control


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "UiRoot"


func clear_group(group: StringName) -> void:
	if group == &"" or not _groups.has(group):
		return
	var node := _groups[group] as Node
	_groups.erase(group)
	_forget_toast(node)
	if _banner == node:
		_banner = null
	if node != null and is_instance_valid(node):
		node.queue_free()


func track(group: StringName, node: Node) -> void:
	if group != &"":
		clear_group(group)
		_groups[group] = node
	if node != null and node.has_signal("finished"):
		node.finished.connect(func(_action: StringName) -> void:
			_on_finished(group, node)
		, CONNECT_ONE_SHOT)


func remember_toast(node: Control) -> void:
	_toasts.append(node)


func set_banner(node: Control) -> void:
	if _banner != null and is_instance_valid(_banner) and _banner != node:
		_banner.queue_free()
	_banner = node


func _on_finished(group: StringName, node: Node) -> void:
	if group != &"" and _groups.get(group) == node:
		_groups.erase(group)
	_forget_toast(node)
	if _banner == node:
		_banner = null


func _forget_toast(node: Node) -> void:
	var next: Array = []
	for item in _toasts:
		if item != node and is_instance_valid(item):
			next.append(item)
	_toasts = next
