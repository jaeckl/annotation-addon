class_name Converts
extends GDScriptAnnotation

## Marks a method as a typed converter: one parameter is the source, the
## return type is the target. id pins the converter from @UseConverter.
## order is lower-first in the ConvertsRegistry queue.
var id: String = ""
var order: int = 0
