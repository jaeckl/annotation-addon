class_name WebPrincipal
extends RefCounted

## Request principal for filters and @AsUser tests.
var name: String = ""
var roles: Array = []


func _init(user_name: String = "", user_roles: Array = []) -> void:
	name = user_name
	roles = user_roles.duplicate()


func has_role(role: String) -> bool:
	return roles.has(role)
