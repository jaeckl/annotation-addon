@Command(name="admin/user", description="Nested admin user tools")
class_name NestedCommands
extends RefCounted

var last_id: String = ""


@Command(name="list", description="List users")
func list_users() -> int:
	return 0


@Command(name="show", description="Show a user")
func show_user(@Argument(name="id") id: String) -> int:
	last_id = id
	return 0
