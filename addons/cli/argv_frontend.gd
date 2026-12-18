class_name ArgvFrontend
extends CliFrontend

## OS argv frontend. Tokens are already split; quit policy is caller-chosen.
var _tokens: PackedStringArray = PackedStringArray()
var allow_quit: bool = false


func _init(tokens: PackedStringArray = PackedStringArray(), quit: bool = false) -> void:
	_tokens = tokens.duplicate()
	allow_quit = quit


func apply_policy(context: CliContext) -> void:
	if context == null:
		return
	context.frontend = CliContext.Frontend.ARGV
	context.allow_quit = allow_quit


func tokens_for(context: CliContext) -> PackedStringArray:
	apply_policy(context)
	return _tokens.duplicate()
