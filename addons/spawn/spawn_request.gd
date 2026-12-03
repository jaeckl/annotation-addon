class_name SpawnRequest
extends RefCounted

## One spawn, as a value. what is a SpawnSpec, a PackedScene, or a Node
## script. target is the parent, or null to use the live @SpawnTarget that
## accepts the body. where is a global position or transform. data is handed
## to @OnSpawn, and a SpawnSpec is its own data when none is set.
var what: Resource = null
var target: Node = null
var where: Variant = null
var data: Variant = null


static func of(asked: Resource) -> SpawnRequest:
	var request := SpawnRequest.new()
	request.what = asked
	return request


func into(parent: Node) -> SpawnRequest:
	target = parent
	return self


func at(place: Variant) -> SpawnRequest:
	where = place
	return self


func with(value: Variant) -> SpawnRequest:
	data = value
	return self
