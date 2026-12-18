@Command(name="greet", description="Greeting tools")
class_name GreetCommands
extends RefCounted

var last_name: String = ""
var last_times: int = 0


@Command(name="hello", description="Say hello")
func hello(
	@Argument(name="name", description="Who to greet") person: String,
	@Option(names=["--times", "-t"], description="Repeat count") times: int = 1,
	context: CliContext = null,
) -> CliResult:
	last_name = person
	last_times = times
	if context != null:
		context.print_out("hello %s x%s" % [person, times])
	return CliResult.ok()
