extends GutTest

## Spawner: build, recycle, hooks, refs, placement, delay.

var box: IOCContainer
var spawner: Spawner
var log: SxLog
var room: Node2D
var scene: PackedScene


func before_each() -> void:
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	scan_errors = _take_errors()
	spawner = box.resolve(Spawner) as Spawner
	log = box.resolve(SxLog) as SxLog
	scene = _repacked("res://test/spawn/sx_body.tscn")
	room = _room()
	assert_not_null(spawner)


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
	room = null


var scan_errors: PackedStringArray = PackedStringArray()


func _take_errors() -> PackedStringArray:
	_drop_scene_noise()
	var found := PackedStringArray()
	for err in get_errors():
		if err.handled:
			continue
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Spawn") != -1 or text.find("Sx") != -1 or text.find("Pooled") != -1:
			found.append(text)
		err.handled = true
	return found


func _room() -> Node2D:
	var packed := load("res://test/spawn/sx_room.tscn") as PackedScene
	var made := packed.instantiate() as Node2D
	get_tree().root.add_child(made)
	_take_errors()
	return made


func _has_error(fragment: String) -> bool:
	for line in _take_errors():
		if line.find(fragment) != -1:
			return true
	return false


func test_pooled_node_without_component_is_not_a_scan_error() -> void:
	for line in scan_errors:
		assert_eq(line.find("SxBody is @Pooled without @Component"), -1, line)


func test_spawn_injects_runs_ready_and_on_spawn() -> void:
	var body := spawner.spawn(scene, room, 7) as SxBody
	assert_not_null(body)
	assert_eq(body.get_parent(), room)
	assert_not_null(body.log, "inject ran")
	assert_eq(body.wakes, 1, "ready ran once")
	assert_eq(body.last_data, 7, "plain data reaches @OnSpawn")
	assert_true(spawner.is_live(body))


func test_hooks_run_parent_first_and_children_first_on_despawn() -> void:
	var body := spawner.spawn(scene, room) as SxBody
	assert_eq(log.lines, ["body:spawn", "part:spawn"])
	log.lines.clear()
	spawner.despawn(body)
	assert_eq(log.lines, ["part:despawn", "body:despawn"])


func test_recycling_reuses_node_and_skips_ready() -> void:
	var first := spawner.spawn(scene, room) as SxBody
	var id := first.get_instance_id()
	spawner.despawn(first)
	assert_false(spawner.is_live(first), "life ends at once")
	await get_tree().process_frame
	assert_null(first.get_parent(), "parked outside the tree")
	assert_eq(first.process_mode, Node.PROCESS_MODE_DISABLED)
	var second := spawner.spawn(scene, room) as SxBody
	assert_eq(second.get_instance_id(), id, "same node comes back")
	assert_eq(second.wakes, 1, "ready does not run again")
	assert_eq(second.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_true(second.visible)
	assert_eq(log.lines.count("body:spawn"), 2, "@OnSpawn runs on each life")


func test_spec_stands_for_its_prefab_and_is_the_data() -> void:
	var spec := SxCreepSpec.new()
	spec.scene = scene
	spec.hp = 9
	var body := spawner.spawn(spec, room) as SxBody
	assert_eq(body.hp, 9)
	assert_eq(spawner.prefab_of(body), scene)


func test_code_only_prefab_is_spawned_from_its_script() -> void:
	var spec := SxCodeSpec.new()
	var body := spawner.spawn(spec, room) as SxPlain
	assert_not_null(body)
	assert_eq(body.born_count, 1, "a hook with no parameter is just called")
	spawner.despawn(body)
	assert_eq(body.ended_count, 1)
	await get_tree().process_frame
	assert_false(is_instance_valid(body) and body.is_inside_tree(), "an unpooled body is freed")


func test_refs_survive_recycling() -> void:
	var first := spawner.spawn(scene, room) as SxBody
	var old_ref := spawner.ref(first)
	assert_eq(old_ref.node, first)
	spawner.despawn(first)
	assert_null(old_ref.node)
	assert_false(old_ref.alive)
	await get_tree().process_frame
	var second := spawner.spawn(scene, room) as SxBody
	assert_eq(second, first, "recycled")
	assert_null(old_ref.node, "the old life stays dead")
	assert_eq(spawner.ref(second).node, second)


func test_despawn_twice_does_nothing() -> void:
	var body := spawner.spawn(scene, room) as SxBody
	log.lines.clear()
	spawner.despawn(body)
	spawner.despawn(body)
	assert_eq(log.lines.count("body:despawn"), 1)
	await get_tree().process_frame
	spawner.despawn(body)
	assert_eq(log.lines.count("body:despawn"), 1, "parked body is not despawned again")
	assert_eq(_take_errors().size(), 0)


func test_spawn_at_places_before_ready_in_global_space() -> void:
	room.position = Vector2(100, 0)
	var body := spawner.spawn_at(scene, room, Vector2(130, 40)) as SxBody
	assert_eq(body.ready_position, Vector2(30, 40), "set before the node entered the tree")
	assert_eq(body.global_position, Vector2(130, 40))


func test_spawn_at_rejects_a_mismatched_where() -> void:
	var body := spawner.spawn_at(scene, room, Vector3(1, 2, 3))
	assert_null(body)
	assert_true(_has_error("needs a Node3D body"))


func test_delay_ends_the_life_later() -> void:
	var body := spawner.spawn(scene, room) as SxBody
	spawner.despawn(body, 0.05)
	assert_true(spawner.is_live(body))
	await get_tree().create_timer(0.2).timeout
	assert_false(spawner.is_live(body))


func test_delay_never_hits_a_later_life() -> void:
	var body := spawner.spawn(scene, room) as SxBody
	spawner.despawn(body, 0.1)
	spawner.despawn(body)
	await get_tree().process_frame
	var again := spawner.spawn(scene, room) as SxBody
	assert_eq(again, body, "recycled")
	await get_tree().create_timer(0.25).timeout
	assert_true(spawner.is_live(again), "the stale timer was dropped")


func test_live_and_despawn_all() -> void:
	var a := spawner.spawn(scene, room) as SxBody
	var b := spawner.spawn(scene, room) as SxBody
	var other := spawner.spawn(SxCodeSpec.new(), room)
	assert_eq(spawner.live().size(), 3)
	assert_eq(spawner.live(scene).size(), 2)
	assert_eq(spawner.live(scene, room).size(), 2)
	spawner.despawn_all(room, scene)
	assert_false(spawner.is_live(a))
	assert_false(spawner.is_live(b))
	assert_true(spawner.is_live(other))


func test_despawn_ends_bodies_spawned_under_it_first() -> void:
	var outer := spawner.spawn(scene, room) as SxBody
	var inner := spawner.spawn(SxCodeSpec.new(), outer) as SxPlain
	assert_true(spawner.is_live(inner))
	spawner.despawn(outer)
	assert_false(spawner.is_live(inner))
	assert_eq(inner.ended_count, 1)


func test_queue_free_is_forgotten_quietly() -> void:
	var body := spawner.spawn(scene, room) as SxBody
	body.queue_free()
	await get_tree().process_frame
	assert_eq(spawner.live().size(), 0)
	assert_eq(_take_errors().size(), 0)


func test_designer_placed_body_runs_hook_and_is_freed() -> void:
	var placed := scene.instantiate() as SxBody
	room.add_child(placed)
	assert_false(spawner.is_live(placed))
	log.lines.clear()
	spawner.despawn(placed)
	assert_eq(log.lines, ["part:despawn", "body:despawn"])
	await get_tree().process_frame
	assert_false(is_instance_valid(placed))


func test_pooling_off_builds_fresh_bodies() -> void:
	var settings := box.resolve(SpawnSettings) as SpawnSettings
	settings.pooling = false
	var first := spawner.spawn(scene, room) as SxBody
	var id := first.get_instance_id()
	spawner.despawn(first)
	await get_tree().process_frame
	var second := spawner.spawn(scene, room) as SxBody
	assert_ne(second.get_instance_id(), id)
	assert_eq(second.wakes, 1)


func test_default_limit_caps_the_parked_bodies() -> void:
	var settings := box.resolve(SpawnSettings) as SpawnSettings
	settings.default_limit = 1
	var a := spawner.spawn(scene, room) as SxBody
	var b := spawner.spawn(scene, room) as SxBody
	spawner.despawn(a)
	spawner.despawn(b)
	await get_tree().process_frame
	var survivors := 0
	for body in [a, b]:
		if is_instance_valid(body):
			survivors += 1
	assert_eq(survivors, 1, "the second body is freed, not parked")


func test_prewarm_parks_bodies_for_the_first_spawns() -> void:
	spawner.prewarm(scene, room, 2)
	var first := spawner.spawn(scene, room) as SxBody
	var second := spawner.spawn(scene, room) as SxBody
	assert_eq(first.wakes, 1, "ready runs when the prewarmed body first enters the tree")
	assert_ne(first, second)
	assert_eq(log.lines.count("body:spawn"), 2)


func test_prewarm_needs_a_pooled_body() -> void:
	spawner.prewarm(SxPlain, room, 1)
	assert_true(_has_error("needs a @Pooled body"))


func test_parked_bodies_are_freed_when_their_scene_leaves() -> void:
	var body := spawner.spawn(scene, room) as SxBody
	spawner.despawn(body)
	await get_tree().process_frame
	assert_true(is_instance_valid(body))
	get_tree().root.remove_child(room)
	assert_false(is_instance_valid(body), "the pool is dropped with its scene")


func test_spawned_and_despawned_events() -> void:
	var watcher := box.resolve(SxWatcher) as SxWatcher
	var body := spawner.spawn(scene, room, 3)
	assert_eq(watcher.spawned.size(), 1)
	var spawned := watcher.spawned[0] as Spawned
	assert_eq(spawned.body, body)
	assert_eq(spawned.target, room)
	assert_eq(spawned.what, scene)
	assert_eq(spawned.data, 3)
	spawner.despawn(body)
	assert_eq(watcher.despawned.size(), 1)
	assert_eq((watcher.despawned[0] as Despawned).body, body)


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
