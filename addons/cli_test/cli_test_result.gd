class_name CliTestResult
extends RefCounted

## Outcome of one in-process CLI invoke for tests.
var code: int = 0
var message: String = ""
var context: CliContext = null
var result: CliResult = null
var _adapter: Object = null


func _init(cli_result: CliResult = null, cli_context: CliContext = null, adapter: Object = null) -> void:
	result = cli_result
	context = cli_context
	_adapter = adapter
	if cli_result != null:
		code = cli_result.code
		message = cli_result.message


func expect_code(expected: int) -> CliTestResult:
	if _adapter != null and _adapter.has_method("assert_eq"):
		_adapter.assert_eq(code, expected)
	return self


func expect_message_contains(fragment: String) -> CliTestResult:
	var hay := message
	if context != null:
		hay = "\n".join(context.messages)
	if _adapter != null and _adapter.has_method("assert_true"):
		_adapter.assert_true(hay.find(fragment) != -1, "expected message to contain '%s'" % fragment)
	return self


func expect_ok() -> CliTestResult:
	return expect_code(0)
