@Component
@RunScope
@Eager
class_name GameSystem
extends GDScriptAnnotation

## Run-scoped gameplay service stereotype. Meta-composes @Component,
## @RunScope, and @Eager onto every use site (AnnotationUtils header walk).
## Optional process order hint for future tick sorting.
var order: int = 0
