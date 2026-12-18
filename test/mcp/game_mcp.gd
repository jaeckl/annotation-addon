@McpServer(name="game-mcp", version="0.1.0", description="Test MCP host")
class_name GameMcp
extends RefCounted

var last_slot: String = ""
var last_force: bool = false
var last_exchange: McpExchange = null


@McpTool(name="list_slots", description="List save slots")
func list_slots() -> Dictionary:
	return {"slots": ["a", "b"]}


@McpTool(name="write_slot", description="Write a save slot")
func write_slot(
	@McpParam(description="Slot id") slot: String,
	force: bool = false,
) -> Dictionary:
	last_slot = slot
	last_force = force
	return {"ok": true, "slot": slot, "force": force}


@McpTool(name="echo")
func echo(message: String, exchange: McpExchange) -> String:
	last_exchange = exchange
	return message
