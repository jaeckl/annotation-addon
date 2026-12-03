@Component
class_name SxArrival
extends RefCounted

@Inject var log: SxLog


@SpawnHandler
func enter(body: SxBody, lane: SxLane) -> void:
	body.position = Vector2(5, 5)
	log.add("arrive:%s:%s" % [body.is_inside_tree(), lane.name])