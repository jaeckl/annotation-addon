@McpServer(name="await-mcp")
class_name AwaitMcp
extends RefCounted


@McpTool(name="ping")
func ping() -> String:
	await Engine.get_main_loop().process_frame
	return "pong"
