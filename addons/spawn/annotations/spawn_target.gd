class_name SpawnTarget
extends GDScriptAnnotation

## Marks the script of a node that bodies are spawned under. accepts is the
## body class the node takes, and a subclass is taken too. No class takes any
## body. limit is the most live bodies of that class under the node. 0 is no
## limit. The annotation may be repeated, one mark per class.
var accepts: GDScript = null
var limit: int = 0
const repeatable := true
