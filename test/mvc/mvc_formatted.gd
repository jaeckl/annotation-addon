@Component
@Model
class_name MvcFormatted
extends RefCounted

## Weave fixture: raw @Property sources + @Formatted display strings.

@Property
var gold: int = 0

@Property
var wave_index: int = 1

@Property
var wave_count: int = 1

@Property
@Formatted(from = MvcFormatted::gold, key = "mvc.fmt.gold", template = "Gold: %d")
var gold_text: String = ""

@Property
@Formatted(from = [MvcFormatted::wave_index, MvcFormatted::wave_count], key = "mvc.fmt.wave", template = "Wave: %d / %d")
var wave_text: String = ""
