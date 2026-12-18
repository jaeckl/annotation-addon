class_name McpRegistry
extends RefCounted

## Named MCP tools. IoC-free callers add rows by hand or through McpCompiler.
var tools: Dictionary = {}
var server_name: String = ""
var server_version: String = "0.1.0"
var server_description: String = ""


func add(row: McpToolRow) -> bool:
	if row == null:
		push_error("Mcp: tool row is null.")
		return false
	var tool_name := row.name.strip_edges()
	if tool_name.is_empty():
		push_error("Mcp: tool name is empty.")
		return false
	if tools.has(tool_name):
		push_error("Mcp: duplicate tool '%s'." % tool_name)
		return false
	tools[tool_name] = row
	return true


func get_tool(tool_name: String) -> McpToolRow:
	return tools.get(tool_name) as McpToolRow


func list_tools() -> Array:
	var names: Array = tools.keys()
	names.sort()
	var rows: Array = []
	for tool_name in names:
		rows.append(tools[tool_name])
	return rows


func tool_descriptors() -> Array:
	var descriptors: Array = []
	for row in list_tools():
		var tool := row as McpToolRow
		if tool == null:
			continue
		var item := {
			"name": tool.name,
			"description": tool.description,
			"inputSchema": tool.input_schema,
		}
		if not tool.title.is_empty():
			item["title"] = tool.title
		descriptors.append(item)
	return descriptors
