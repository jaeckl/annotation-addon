class_name CliTestClient
extends RefCounted

## In-process CLI client. Mirrors HttpTestClient for argv commands.
var registry: CommandRegistry
var mapper: FieldMapper = null
var adapter: Object = null
var _tokens: PackedStringArray = PackedStringArray()
var _line: String = ""
var _use_line: bool = false
var _result: CliTestResult = null


func _init(command_registry: CommandRegistry = null, field_mapper: FieldMapper = null, runner: Object = null) -> void:
	registry = command_registry
	mapper = field_mapper
	adapter = runner


func args(tokens: PackedStringArray) -> CliTestClient:
	_tokens = tokens.duplicate()
	_line = ""
	_use_line = false
	_result = null
	return self


func run_line(line: String) -> CliTestClient:
	_tokens = PackedStringArray()
	_line = line
	_use_line = true
	_result = null
	return self


func exchange() -> CliTestResult:
	_send()
	return _result


func expect_code(code: int) -> CliTestClient:
	_send()
	_result.expect_code(code)
	return self


func expect_ok() -> CliTestClient:
	return expect_code(0)


func expect_message_contains(fragment: String) -> CliTestClient:
	_send()
	_result.expect_message_contains(fragment)
	return self


func reset() -> void:
	_result = null
	_tokens = PackedStringArray()
	_line = ""
	_use_line = false


func _send() -> void:
	if _result != null:
		return
	var context := CliContext.new()
	context.allow_quit = false
	context.help_enabled = true
	var outcome: CliResult
	if _use_line:
		outcome = registry.invoke_line(_line, context, mapper)
	else:
		outcome = registry.invoke(_tokens, context, mapper)
	_result = CliTestResult.new(outcome, context, adapter)
