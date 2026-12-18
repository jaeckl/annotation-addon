class_name WebSocketMapping
extends GDScriptAnnotation

## Marks a handler that accepts a WebSocket upgrade on this path.
## The first parameter should be WebSocketSession (or WebExchange).
var path: String = ""
const repeatable := true
