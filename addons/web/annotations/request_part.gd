class_name RequestPart
extends GDScriptAnnotation

## Binds one multipart/form-data part. name defaults to the parameter name.
## File parts bind to Dictionary {filename, content_type, bytes, text} or String.
var name: String = ""
var required: bool = true
