class_name CliResult
extends RefCounted

## Handler return with an exit code, optional message, and quit flag.
var code: int = 0
var message: String = ""
var should_quit: bool = true
## When true (default), runners print message to stdout (code 0) or stderr.
var echo: bool = true


static func ok(message: String = "") -> CliResult:
	return of(0, message)


static func fail(code: int = 2, message: String = "") -> CliResult:
	return of(code, message)


static func of(code: int, message: String = "") -> CliResult:
	var result := CliResult.new()
	result.code = code
	result.message = message
	return result


func with_message(text: String) -> CliResult:
	message = text
	return self


func with_quit(flag: bool) -> CliResult:
	should_quit = flag
	return self


func with_echo(flag: bool) -> CliResult:
	echo = flag
	return self


func apply_to(context: CliContext) -> void:
	if context == null or not echo or message.is_empty():
		return
	if code == 0:
		context.print_out(message)
	else:
		context.print_err(message)
