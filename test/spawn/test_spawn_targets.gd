extends GutTest

## @SpawnTarget, @SpawnGuard, @SpawnHandler and @Spawns.

var box: IOCContainer
var spawner: Spawner
var log: SxLog
var watcher: SxWatcher
var room: Node2D
var body_scene: PackedScene


func before_each() -> void:
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	_take_errors()
	spawner = box.resolve(Spawner) as Spawner
	log = box.resolve(SxLog) as SxLog
	watcher = box.resolve(SxWatcher) as SxWatcher
	body_scene = _repacked("res://test/spawn/sx_body.tscn")
	var packed := load("res://test/spawn/sx_room.tscn") as PackedScene
	room = packed.instantiate() as Node2D
	get_tree().root.add_child(room)
	_take_errors()


func after_each() -> void:
	_drop_scene_noise()
	if spawner != null:
		spawner.close()
	if box != null:
		box.shutdown()
	if room != null and is_instance_valid(room):
		room.free()
	box = null
	spawner = null
	log = null
	watcher = null
	room = null


func _take_errors() -> PackedStringArray:
	_drop_scene_noise()
	var found := PackedStringArray()
	for err in get_errors():
		if err.handled:
			continue
		found.append("%s %s" % [err.code, err.rationale])
		err.handled = true
	return found


func _has_error(fragment: String) -> bool:
	for line in _take_errors():
		if line.find(fragment) != -1:
			return true
	return false


func _lane(name: String = "Lane") -> SxLane:
	var lane := SxLane.new()
	lane.name = name
	room.add_child(lane)
	return lane


func _lot(name: String = "Lot") -> SxLot:
	var lot := SxLot.new()
	lot.name = name
	room.add_child(lot)
	return lot


func _building(label: String, cost: int) -> SxBuildingSpec:
	var spec := SxBuildingSpec.new()
	spec.label = label
	spec.cost = cost
	spec.scene = PackedScene.new()
	var made := SxBuilding.new()
	spec.scene.pack(made)
	made.free()
	return spec


func test_no_parent_uses_the_one_live_target_and_runs_handlers() -> void:
	var lane := _lane()
	var body := spawner.spawn(body_scene) as SxBody
	assert_not_null(body)
	assert_eq(body.get_parent(), lane)
	assert_eq(body.ready_position, Vector2(5, 5), "the handler placed it before the tree")
	assert_true(log.lines.has("arrive:false:Lane"), "handler ran before the body entered the tree")


func test_no_live_target_is_an_error() -> void:
	assert_null(spawner.spawn(body_scene))
	assert_true(_has_error("no live @SpawnTarget accepts"))


func test_two_live_targets_are_an_error() -> void:
	_lane("A")
	_lane("B")
	assert_null(spawner.spawn(body_scene))
	assert_true(_has_error("2 live @SpawnTargets accept"))


func test_a_target_that_leaves_is_forgotten() -> void:
	var lane := _lane("A")
	lane.free()
	var other := _lane("B")
	var body := spawner.spawn(body_scene) as SxBody
	assert_eq(body.get_parent(), other)


func test_explicit_parent_still_runs_handlers() -> void:
	var lane := _lane()
	_lane("Second")
	var body := spawner.spawn(body_scene, lane) as SxBody
	assert_eq(body.get_parent(), lane)
	assert_true(log.lines.has("arrive:false:Lane"))


func test_a_target_refuses_a_class_it_does_not_accept() -> void:
	var lane := _lane()
	assert_null(spawner.spawn(SxPlain, lane))
	assert_true(_has_error("does not accept"))
	assert_eq(lane.get_child_count(), 0, "nothing was built under it")


func test_a_plain_parent_accepts_any_body() -> void:
	var body := spawner.spawn(SxPlain, room)
	assert_not_null(body)


func test_target_limit_refuses_silently_and_publishes_the_reason() -> void:
	var lot := _lot()
	var rules := box.resolve(SxRules) as SxRules
	rules.wallet.gold = 100
	var first := spawner.spawn(_building("Farm", 10), lot)
	assert_not_null(first)
	var second := spawner.spawn(_building("Mill", 10), lot)
	assert_null(second)
	assert_eq(_take_errors().size(), 0, "a full lot is a rule, not a mistake")
	assert_eq(watcher.refused.size(), 1)
	var refused := watcher.refused[0] as SpawnRefused
	assert_eq(refused.reason, Spawner.REASON_TARGET_FULL)
	assert_eq(refused.target, lot)


func test_limit_frees_up_after_despawn() -> void:
	var lot := _lot()
	var rules := box.resolve(SxRules) as SxRules
	rules.wallet.gold = 100
	var first := spawner.spawn(_building("Farm", 1), lot)
	spawner.despawn(first)
	assert_not_null(spawner.spawn(_building("Farm", 1), lot))


func test_guard_refuses_with_its_reason_and_builds_nothing() -> void:
	var lot := _lot()
	var rules := box.resolve(SxRules) as SxRules
	rules.wallet.gold = 5
	var spec := _building("Farm", 10)
	assert_null(spawner.spawn(spec, lot))
	assert_eq(lot.get_child_count(), 0)
	assert_eq(rules.wallet.gold, 5, "no cash is taken for a refused spawn")
	assert_eq(watcher.refused.size(), 1)
	var refused := watcher.refused[0] as SpawnRefused
	assert_eq(refused.reason, "build.no_cash")
	assert_eq(refused.what, spec)


func test_handler_takes_the_data_and_runs_before_the_tree() -> void:
	var lot := _lot()
	var rules := box.resolve(SxRules) as SxRules
	rules.wallet.gold = 25
	var building := spawner.spawn(_building("Farm", 10), lot) as SxBuilding
	assert_not_null(building)
	assert_eq(rules.wallet.gold, 15)
	assert_eq(building.label, "Farm", "@OnSpawn still receives the spec")
	assert_true(log.lines.has("settle:false:Lot"))


func test_allows_asks_the_same_rules_without_building() -> void:
	var lot := _lot()
	var rules := box.resolve(SxRules) as SxRules
	var spec := _building("Farm", 10)
	rules.wallet.gold = 0
	assert_false(spawner.allows(spec, lot))
	rules.wallet.gold = 10
	assert_true(spawner.allows(spec, lot))
	assert_eq(lot.get_child_count(), 0)
	assert_eq(watcher.refused.size(), 0, "a dry run publishes nothing")
	assert_true(spawner.allows(spec), "one live target is found without a parent")


func test_allows_is_false_when_the_target_is_full_or_missing() -> void:
	var spec := _building("Farm", 1)
	assert_false(spawner.allows(spec), "no target")
	var lot := _lot()
	var rules := box.resolve(SxRules) as SxRules
	rules.wallet.gold = 10
	spawner.spawn(spec, lot)
	assert_false(spawner.allows(spec, lot), "full")
	assert_eq(_take_errors().size(), 0)


func test_spawns_method_returns_a_request_and_the_caller_gets_null() -> void:
	var director := box.resolve(SxDirector) as SxDirector
	var lot := _lot()
	director.lot = lot
	var rules := box.resolve(SxRules) as SxRules
	rules.wallet.gold = 50
	var result: Variant = director.pick(_building("Farm", 20))
	assert_null(result, "the caller receives null")
	assert_eq(lot.get_child_count(), 1)
	assert_eq(rules.wallet.gold, 30)


func test_spawns_method_returning_null_spawns_nothing() -> void:
	var director := box.resolve(SxDirector) as SxDirector
	assert_null(director.none())
	assert_eq(_take_errors().size(), 0)


func test_spawns_batch_spawns_each_item() -> void:
	var director := box.resolve(SxDirector) as SxDirector
	var spec := SxCreepSpec.new()
	spec.scene = body_scene
	director.burst(spec, room)
	assert_eq(spawner.live(body_scene, room).size(), 2)


func test_spawns_on_an_event_listener_spawns_instead_of_publishing() -> void:
	var director := box.resolve(SxDirector) as SxDirector
	var lane := _lane()
	director.lane = lane
	var spec := SxCreepSpec.new()
	spec.scene = body_scene
	var ping := SxPing.new()
	ping.spec = spec
	var events := box.resolve(EventPublisher) as EventPublisher
	events.publish(ping)
	assert_eq(lane.get_child_count(), 1, "the listener's return spawned")
	assert_eq(_take_errors().size(), 0, "the null return published nothing and raised nothing")


func test_spawns_returning_the_wrong_type_spawns_nothing() -> void:
	var director := box.resolve(SxDirector) as SxDirector
	assert_null(director.wrong())
	assert_true(_has_error("not something to spawn"))


func _drop_scene_noise() -> void:
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("NoSuchAddon") != -1 or text.find("not a global class") != -1:
			err.handled = true


# A scene with no file path, so entering the tree does not open a container scene.
func _repacked(path: String) -> PackedScene:
	var original := (load(path) as PackedScene).instantiate()
	var copy := PackedScene.new()
	copy.pack(original)
	original.free()
	return copy
