class_name McpExchange
extends RefCounted

## Escape hatch passed into a tool method. Not part of inputSchema.
var tool_name: String = ""
var arguments: Dictionary = {}
var session: McpSession = null
