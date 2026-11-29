@GameSystem
class_name GameSystemProbe
extends RefCounted

var ready_mark := false


@Ready
func arm() -> void:
	ready_mark = true
