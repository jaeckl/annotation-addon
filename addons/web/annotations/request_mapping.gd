class_name RequestMapping
extends GDScriptAnnotation

## Class prefix, or a method mapping. An empty method matches any verb when the
## mark sits on a method. Repeatable on a method so one handler can serve two paths.
var path: String = ""
var method: String = ""
var consumes: String = ""
var produces: String = "application/json"
const repeatable := true
