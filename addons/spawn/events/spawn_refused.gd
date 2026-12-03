class_name SpawnRefused
extends Event

## Published when a full target or a @SpawnGuard refuses a spawn. reason is
## the guard's message key, or Spawner.REASON_TARGET_FULL.
var what: Resource
var target: Node
var reason: String = ""
