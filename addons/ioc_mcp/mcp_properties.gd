@ConfigurationProperties(prefix="mcp")
class_name McpProperties
extends RefCounted

## mcp/* settings bound from the IoC property environment.
@export var enabled: bool = false
@export var server_name: String = "godot"
@export var server_version: String = "0.1.0"
@export var protocol_version: String = "2024-11-05"
@export var fail_on_registry_error: bool = false
@export var error_detail: bool = false
