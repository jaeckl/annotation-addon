class_name McpToolRow
extends RefCounted

## One registered MCP tool.
var name: String = ""
var description: String = ""
var title: String = ""
var input_schema: Dictionary = {}
var callable: Callable = Callable()
var host: Object = null
var method: StringName = &""
var bind_plan: McpBindPlan = null
var label: String = ""
