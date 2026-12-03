class_name Spawned
extends Event

## Published after a body is in the tree and its @OnSpawn methods ran.
## what is the SpawnSpec or prefab that was asked for.
var body: Node
var target: Node
var what: Resource
var data: Variant
