@Command(name="prep", description="Prepare/validate Style A")
class_name PreparedCommands
extends RefCounted

var last_name: String = ""


@Command(name="greet")
func greet(
	@Argument(name="name") @Trim @NotEmpty name: String,
) -> int:
	last_name = name
	return 0
