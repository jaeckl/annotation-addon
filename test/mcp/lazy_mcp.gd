@Lazy
@McpServer(name="lazy-mcp")
class_name LazyMcp
extends RefCounted


@McpTool(name="ping")
func ping() -> String:
	return "pong"
