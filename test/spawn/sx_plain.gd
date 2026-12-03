class_name SxPlain
extends Node2D

var born_count := 0
var ended_count := 0


@OnSpawn
func born() -> void:
	born_count += 1


@OnDespawn
func ended() -> void:
	ended_count += 1