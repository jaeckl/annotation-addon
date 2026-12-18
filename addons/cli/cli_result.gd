class_name CliResult
extends RefCounted

## Handler return with an exit code, optional message, and quit flag.
var code: int = 0
var message: String = ""
var should_quit: bool = true


static func ok(message: String = "") -> CliResult:
	var result := CliResult.new()
	result.code = 0
	result.message = message
	return result


static func fail(code: int = 2, message: String = "") -> CliResult:
	var result := CliResult.new()
	result.code = code
	result.message = message
	return result
