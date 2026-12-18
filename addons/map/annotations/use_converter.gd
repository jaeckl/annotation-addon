class_name UseConverter
extends GDScriptAnnotation

## Pins a field (or a composed annotation class) to a registered
## @Converts(id=…). Put this on a field, or as a header meta on a custom
## annotation class that then marks the field.
var id: String = ""
