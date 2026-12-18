@Command(name="tags", description="Arity tools")
class_name ArityCommands
extends RefCounted

var last_tags: PackedStringArray = PackedStringArray()
var last_note: String = ""


@Command(name="add")
func add_tags(
	@Argument(name="tag", arity="1..*") tags: PackedStringArray,
	@Option(names=["--note", "-n"], arity="0..1") note: String = "",
) -> int:
	last_tags = tags
	last_note = note
	return 0
