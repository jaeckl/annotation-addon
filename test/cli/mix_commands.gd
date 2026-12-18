@Command(name="mix", description="Illegal mix of bind styles")
class_name MixCommands
extends RefCounted


@Command(name="write")
func write_slot(
	args: WriteSlotArgs,
	@Option(names=["--extra"]) extra: bool = false,
) -> int:
	return 0
