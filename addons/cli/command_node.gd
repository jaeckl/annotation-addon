class_name CommandNode
extends RefCounted

## One node in the command tree. Groups have children. Leaves have a handler.
var name: String = ""
var description: String = ""
var usage: String = ""
var hidden: bool = false
var epilog: String = ""
var path: PackedStringArray = PackedStringArray()
var host: Object = null
var method: StringName = &""
var handler: Callable = Callable()
var bind_plan: BindPlan = null
var children: Dictionary = {}
var label: String = ""


func is_leaf() -> bool:
	return handler.is_valid() or not String(method).is_empty()


func child(child_name: String) -> CommandNode:
	return children.get(child_name) as CommandNode


func add_child(node: CommandNode) -> bool:
	if node == null or node.name.is_empty():
		return false
	if children.has(node.name):
		return false
	children[node.name] = node
	return true


func sorted_children() -> Array:
	var names: Array = children.keys()
	names.sort()
	var out: Array = []
	for child_name in names:
		out.append(children[child_name])
	return out
