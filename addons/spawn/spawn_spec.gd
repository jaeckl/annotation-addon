class_name SpawnSpec
extends Resource

## Data that says what to spawn. The spawner builds prefab() and hands this
## resource to @OnSpawn as the data. A body drawn in code overrides prefab()
## to return its script.
@export var scene: PackedScene


func prefab() -> Resource:
	return scene
