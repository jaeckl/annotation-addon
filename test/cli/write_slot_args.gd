class_name WriteSlotArgs
extends RefCounted

@Argument(name="slot", description="Slot id")
var slot: String = ""

@Option(names=["--force", "-f"], description="Overwrite")
var force: bool = false
