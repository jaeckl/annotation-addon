@Component
class_name SxWatcher
extends RefCounted

var spawned: Array = []
var despawned: Array = []
var refused: Array = []


@EventListener
func on_spawned(event: Spawned) -> void:
	spawned.append(event)


@EventListener
func on_despawned(event: Despawned) -> void:
	despawned.append(event)


@EventListener
func on_refused(event: SpawnRefused) -> void:
	refused.append(event)