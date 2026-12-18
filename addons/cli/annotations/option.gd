class_name Option
extends GDScriptAnnotation

## Named option on a command parameter or DTO field. Empty names default to
## --<param-or-field> with underscores as hyphens. Arity "0" is a flag.
## Arity "1" with required=false and a default (annotation or GDScript) is optional.
## Use Array (not PackedStringArray()) so the attribute default is a constant.
var names: Array = []
var description: String = ""
var required: bool = false
var default_value: String = ""
var arity: String = "1"
var hidden: bool = false
