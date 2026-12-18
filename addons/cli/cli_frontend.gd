class_name CliFrontend
extends RefCounted

## Port: supply argv tokens and apply frontend policy (kind, quit, sinks).
## ArgvFrontend and ConsoleFrontend are the concrete frontends.


func apply_policy(context: CliContext) -> void:
	pass


func tokens_for(context: CliContext) -> PackedStringArray:
	apply_policy(context)
	return PackedStringArray()


## Parse tokens for this frontend. Override when tokenization can fail.
func prepare(context: CliContext) -> Dictionary:
	apply_policy(context)
	return {"ok": true, "tokens": tokens_for(context), "message": ""}
