class_name SpawnGuard
extends GDScriptAnnotation

## Marks a component method that may refuse a spawn. The method takes what
## was asked for and the target, and returns a bool. The parameter types
## select the spawns it is asked about. reason is the message key a refusal
## carries in SpawnRefused.
var reason: String = ""
