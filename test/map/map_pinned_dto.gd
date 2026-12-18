class_name MapPinnedDto
extends RefCounted

@SlashDatePin
var starts_at: DateValue

@UseConverter(id="slash_date")
var also: DateValue
