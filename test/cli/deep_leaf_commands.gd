@Command(name="ops", description="Ops root")
class_name DeepLeafCommands
extends RefCounted

var ran: bool = false


@Command(name="db/migrate", description="Run migrations")
func migrate() -> CliResult:
	ran = true
	return CliResult.ok("migrated").with_quit(false)
