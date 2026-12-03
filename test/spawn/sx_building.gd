class_name SxBuilding
extends Node2D

var label := ""


@OnSpawn
func start(spec: SxBuildingSpec) -> void:
	label = spec.label