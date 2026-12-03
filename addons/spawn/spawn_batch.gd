class_name SpawnBatch
extends RefCounted

## Several spawns a @Spawns method returns at once. An item is a
## SpawnRequest, a SpawnSpec, or a PackedScene.
var items: Array = []


static func of(entries: Array) -> SpawnBatch:
	var batch := SpawnBatch.new()
	batch.items = entries
	return batch
