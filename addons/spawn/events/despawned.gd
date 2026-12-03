class_name Despawned
extends Event

## Published when despawn ends a body's life, after its @OnDespawn methods
## ran. The body is still valid here and is freed at the end of the frame.
var body: Node
var target: Node
var what: Resource
