@Component
class_name SxDirector
extends RefCounted

var lot: SxLot


@Spawns
func pick(spec: SxBuildingSpec) -> SpawnRequest:
	return SpawnRequest.of(spec).into(lot)


@Spawns
func none() -> SpawnRequest:
	return null


@Spawns
func burst(spec: SxCreepSpec, parent: Node) -> SpawnBatch:
	var first := SpawnRequest.of(spec).into(parent).at(Vector2(1, 1))
	return SpawnBatch.of([first, SpawnRequest.of(spec).into(parent)])


@EventListener
@Spawns
func on_ping(ping: SxPing) -> SpawnRequest:
	return SpawnRequest.of(ping.spec).into(lane)


@Spawns
func wrong() -> Event:
	return SxPing.new()


var lane: SxLane