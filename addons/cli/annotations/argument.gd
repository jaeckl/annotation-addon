class_name Argument
extends GDScriptAnnotation

## Positional argument on a command parameter or DTO field. Empty name uses
## the parameter or field name. Arity "1..*" is varargs and must be last.
var name: String = ""
var description: String = ""
var required: bool = true
var default_value: String = ""
var arity: String = "1"
