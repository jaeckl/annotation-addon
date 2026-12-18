@Command(name="prep-dto", description="Prepare/validate Style B")
class_name PreparedDtoCommands
extends RefCounted

var last: PreparedDto = null


@Command(name="make")
func make(args: PreparedDto) -> int:
	last = args
	return 0
