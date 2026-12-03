@Pooled
class_name SxBody
extends Node2D

@Inject var log: SxLog

var wakes := 0
var ready_position := Vector2.ZERO
var last_data: Variant = null
var hp := 0


func _ready() -> void:
	wakes += 1
	ready_position = position


@OnSpawn
func on_spawn(data) -> void:
	last_data = data
	if data is SxCreepSpec:
		hp = (data as SxCreepSpec).hp
	log.add("body:spawn")


@OnDespawn
func on_despawn() -> void:
	log.add("body:despawn")