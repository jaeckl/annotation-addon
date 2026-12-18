class_name RestController
extends GDScriptAnnotation

## JSON HTTP controller. Implies a response body. Optional class path prefix,
## same meaning as @RequestMapping on the class. The IoC bridge registers this
## mark as a product, so @Component is redundant.
var path: String = ""
