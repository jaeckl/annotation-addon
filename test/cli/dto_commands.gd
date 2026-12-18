@Command(name="dto", description="DTO bind tools")
class_name DtoCommands
extends RefCounted

var last: WriteSlotArgs = null


@Command(name="write", description="Write via DTO")
func write_slot(args: WriteSlotArgs) -> int:
	last = args
	return 0
