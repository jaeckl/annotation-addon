class_name SpawnRef
extends RefCounted

## A handle to one life of a spawned body. A recycled node is still a valid
## instance, so is_instance_valid cannot tell a new life from the old one.
## node is the body while that life lasts, and null after despawn, even when
## the node is spawned again.
var node: Node:
	get:
		if _spawner == null or _weak == null:
			return null
		var body := _weak.get_ref() as Node
		if body == null or _spawner.generation(body) != _generation:
			return null
		return body
var alive: bool:
	get:
		return node != null

var _spawner: Spawner
var _weak: WeakRef
var _generation := 0


static func of(spawner: Spawner, body: Node) -> SpawnRef:
	var made := SpawnRef.new()
	made._spawner = spawner
	if body != null and is_instance_valid(body):
		made._weak = weakref(body)
		made._generation = spawner.generation(body)
	return made
