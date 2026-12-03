class_name SxPart
extends Node2D

@Inject var log: SxLog


@OnSpawn
func on_spawn() -> void:
	log.add("part:spawn")


@OnDespawn
func on_despawn() -> void:
	log.add("part:despawn")