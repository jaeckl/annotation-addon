@Command(name="save", description="Save-slot tools")
class_name SaveCommands
extends RefCounted

var listed: PackedStringArray = PackedStringArray()
var last_slot: String = ""
var last_force: bool = false


@Command(name="list", description="List slots")
func list_slots() -> int:
	listed = PackedStringArray(["alpha", "beta"])
	return 0


@Command(name="write", description="Write a slot")
func write_slot(
	@Argument(name="slot", description="Slot id") slot: String,
	@Option(names=["--force", "-f"], description="Overwrite") force: bool = false,
) -> int:
	last_slot = slot
	last_force = force
	return 0


@CliIgnore
func helper() -> void:
	pass
