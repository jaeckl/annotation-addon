class_name McpParam
extends GDScriptAnnotation

## Optional parameter metadata for JSON Schema. Reflection still drives types;
## this mark overrides name, description, and required.
var name: String = ""
var description: String = ""
var required: bool = true
