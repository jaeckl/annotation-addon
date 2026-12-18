class_name Command
extends GDScriptAnnotation

## Command group (class) or leaf (method). Class-level mark implies an IoC
## product when ioc_cli is present. Empty name uses kebab-case of the class
## or method name.
var name: String = ""
var description: String = ""
var usage: String = ""
var hidden: bool = false
var mixin: bool = false
