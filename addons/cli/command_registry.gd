class_name CommandRegistry
extends RefCounted

## Root of the command tree. IoC-free callers add leaves by hand or through
## CommandCompiler. Resolve walks positional tokens until an option.
var root: CommandNode = CommandNode.new()
var help_show_hidden: bool = false


func _init() -> void:
	root.name = ""
	root.description = "Commands"


func add_group(path: PackedStringArray, description: String = "", hidden: bool = false) -> CommandNode:
	var node := _ensure_path(path)
	if node == null:
		return null
	if not description.is_empty() and node.description.is_empty():
		node.description = description
	node.hidden = hidden
	return node


func add_leaf(path: PackedStringArray, callable: Callable, plan: BindPlan, description: String = "", usage: String = "", hidden: bool = false, label: String = "") -> CommandNode:
	if path.is_empty():
		push_error("Cli: leaf path is empty.")
		return null
	var parent_path := PackedStringArray()
	for i in range(path.size() - 1):
		parent_path.append(path[i])
	var parent := _ensure_path(parent_path)
	if parent == null:
		return null
	var leaf_name := String(path[path.size() - 1])
	if parent.children.has(leaf_name):
		push_error("Cli: duplicate command path '%s'." % " ".join(path))
		return null
	var leaf := CommandNode.new()
	leaf.name = leaf_name
	leaf.description = description
	leaf.usage = usage
	leaf.hidden = hidden
	leaf.path = path.duplicate()
	leaf.handler = callable
	leaf.bind_plan = plan
	leaf.label = label
	parent.children[leaf_name] = leaf
	return leaf


func resolve(tokens: PackedStringArray) -> Dictionary:
	var node := root
	var index := 0
	while index < tokens.size():
		var token := String(tokens[index])
		if token.begins_with("-"):
			break
		var next := node.child(token)
		if next == null:
			break
		node = next
		index += 1
	var rest := PackedStringArray()
	for i in range(index, tokens.size()):
		rest.append(tokens[i])
	return {"node": node, "consumed": index, "rest": rest}


func roots() -> Array:
	return root.sorted_children()


## Run one invocation from tokens (same parse → bind → convert → call path).
func invoke(tokens: PackedStringArray, context: CliContext = null, mapper: FieldMapper = null) -> CliResult:
	var ctx := context if context != null else CliContext.new()
	return ArgvParser.new().parse_and_run(self, tokens, ctx, mapper)


## Tokenize a console line and invoke. Applies CONSOLE no-quit policy when
## context has no frontend set yet; pass a ConsoleFrontend-prepared context
## to keep custom sinks.
func invoke_line(line: String, context: CliContext = null, mapper: FieldMapper = null) -> CliResult:
	var frontend := ConsoleFrontend.new(line)
	return invoke_with(frontend, context, mapper)


## Run one invocation through a CliFrontend (ArgvFrontend / ConsoleFrontend).
func invoke_with(frontend: CliFrontend, context: CliContext = null, mapper: FieldMapper = null) -> CliResult:
	var ctx := context if context != null else CliContext.new()
	if frontend == null:
		return CliResult.fail(2, "Cli: no frontend.")
	var prepared := frontend.prepare(ctx)
	if not bool(prepared.get("ok", false)):
		var failed := CliResult.fail(2, String(prepared.get("message", "Cli: bad line.")))
		failed.apply_to(ctx)
		return failed
	var tokens: PackedStringArray = prepared.get("tokens", PackedStringArray())
	return invoke(tokens, ctx, mapper)


func _ensure_path(path: PackedStringArray) -> CommandNode:
	var node := root
	var built := PackedStringArray()
	for piece in path:
		var name := String(piece).strip_edges()
		if name.is_empty():
			push_error("Cli: empty command segment.")
			return null
		built.append(name)
		var child := node.child(name)
		if child == null:
			child = CommandNode.new()
			child.name = name
			child.path = built.duplicate()
			node.children[name] = child
		node = child
	return node
