@Component
class_name Spawner
extends RefCounted

## Spawns and despawns nodes. The PackedScene (or the GDScript of a body drawn
## in code) is the identity and the pool key. A SpawnSpec stands in for its
## prefab and is the data @OnSpawn receives. The pipeline for one spawn is:
## target, @SpawnTarget filter, @SpawnGuard methods, build or recycle,
## placement, @SpawnHandler methods, add to the target, @OnSpawn, Spawned.
##
## A body is recycled when its root script is @Pooled. Recycled bodies wait
## outside the tree, keyed by prefab and by the scene that held them, and are
## freed when that scene leaves. A despawned body leaves the tree at the end of
## the frame, so a spawn in the same frame builds a new body.
##
## Components that carry @SpawnHandler, @SpawnGuard or @Spawns methods are
## found among the products visible from the target. Handlers and guards on a
## scene node are not supported.

const REASON_TARGET_FULL := "spawn.target_full"

const _PARKED := &"spawn_parked"
const _MODE := &"spawn_mode"
const _SHOWN := &"spawn_shown"

const _ADMIT := 0
const _REFUSED_CLASS := 1
const _REFUSED_FULL := 2
const _REFUSED_GUARD := 3

@Inject var events: EventPublisher
@Inject var wiring: SpawnWiring
@Inject var settings: SpawnSettings

var _lives: Dictionary = {}
var _parked: Dictionary = {}
var _targets: Dictionary = {}
var _marks: Dictionary = {}
var _scene_scripts: Dictionary = {}
var _next_generation := 0
var _tree: SceneTree


## Builds or recycles the prefab, puts it under parent and returns it. what is
## a PackedScene, a GDScript, a SpawnSpec or a SpawnRequest. Without a parent
## the one live @SpawnTarget that accepts the body is used. Returns null when
## the spawn is refused or cannot be built.
func spawn(what: Variant, parent: Node = null, data: Variant = null) -> Node:
	var request := _as_request(what)
	if request == null:
		return null
	if parent != null:
		request.target = parent
	if data != null:
		request.data = data
	return _run(request)


## Like spawn, with a global position or transform applied before the body
## enters the tree. where is a Vector2, Vector3, Transform2D or Transform3D.
func spawn_at(what: Variant, parent: Node, where: Variant, data: Variant = null) -> Node:
	var request := _as_request(what)
	if request == null:
		return null
	if parent != null:
		request.target = parent
	request.where = where
	if data != null:
		request.data = data
	return _run(request)


## Ends the body's life: @OnDespawn runs, refs go null, Despawned is published.
## The body is parked or freed at the end of the frame. A delay is dropped if
## the life ends earlier, so it never reaches a later life of a recycled body.
## Despawning a body twice, or one already freed, does nothing.
func despawn(node: Node, delay: float = 0.0) -> void:
	if node == null or not is_instance_valid(node):
		return
	if delay > 0.0:
		_ensure_tracking()
		var generation_now := generation(node)
		var weak := weakref(node)
		_tree.create_timer(delay).timeout.connect(_on_delay.bind(weak, generation_now))
		return
	_end(node)


## A handle to the body's current life. Its node is null once that life ends.
func ref(node: Node) -> SpawnRef:
	return SpawnRef.of(self, node)


func is_live(node: Node) -> bool:
	return generation(node) != 0


## The number of the body's current life, or 0 when it is not a live spawn.
func generation(node: Node) -> int:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return 0
	var life: Dictionary = _lives.get(node.get_instance_id(), {})
	if life.is_empty():
		return 0
	return int(life["generation"])


## Builds count bodies of a recyclable prefab and parks them, so the first
## spawns do not pay for construction. The parent chooses the scene they wait in.
func prewarm(prefab: Resource, parent: Node, count: int) -> void:
	var asked := prefab
	if asked is SpawnSpec:
		asked = (asked as SpawnSpec).prefab()
	if not _is_prefab(asked):
		push_error("Spawn: prewarm needs a PackedScene or a GDScript.")
		return
	_ensure_tracking()
	var script := _body_script(asked)
	if not _recyclable(script):
		push_error("Spawn: prewarm needs a @Pooled body.")
		return
	var scene_id := _scene_id_of(parent)
	var waiting := _waiting(scene_id, asked)
	var cap := _cap_of(script)
	while waiting.size() < count and (cap <= 0 or waiting.size() < cap):
		var node := _make(asked)
		if node == null:
			return
		node.set_meta(_PARKED, true)
		waiting.append(node)


## Asks the target rule and the guards without building anything. A menu uses
## it to grey out what a spawn would refuse. Nothing is published or reported.
func allows(what: Variant, target: Node = null) -> bool:
	_ensure_tracking()
	var request := _as_request(what)
	if request == null:
		return false
	request.target = target
	var plan := _plan(request, false)
	if plan.is_empty():
		return false
	var verdict := _admission(plan["asked"], plan["script"], plan["target"])
	return int(verdict["verdict"]) == _ADMIT


## Live spawned bodies, optionally of one prefab and under one node.
func live(prefab: Resource = null, under: Node = null) -> Array[Node]:
	var found: Array[Node] = []
	var wanted := _prefab_of_asked(prefab)
	for life in _live_lives():
		var node := life["node"] as Node
		if wanted != null and life["prefab"] != wanted:
			continue
		if under != null and not under.is_ancestor_of(node):
			continue
		found.append(node)
	return found


func despawn_all(under: Node = null, prefab: Resource = null) -> void:
	for node in live(prefab, under):
		_end(node)


## The prefab a live body was spawned from, or null.
func prefab_of(node: Node) -> Resource:
	if generation(node) == 0:
		return null
	var life: Dictionary = _lives[node.get_instance_id()]
	return life["prefab"] as Resource


## Takes what a @Spawns method returned: null, a SpawnSpec, a PackedScene, a
## SpawnRequest or a SpawnBatch. Anything else is an error and spawns nothing.
func accept(result: Variant, label: String = "") -> void:
	if result == null:
		return
	if result is SpawnBatch:
		for item in (result as SpawnBatch).items:
			accept(item, label)
		return
	if result is SpawnRequest or result is SpawnSpec or result is PackedScene or result is GDScript:
		spawn(result)
		return
	var shown := type_string(typeof(result))
	if result is Object:
		shown = (result as Object).get_class()
	push_error("Spawn: %s returned %s, not something to spawn." % [label, shown])


@OnDestroy
func close() -> void:
	if _tree != null:
		if _tree.node_added.is_connected(_on_added):
			_tree.node_added.disconnect(_on_added)
		if _tree.node_removed.is_connected(_on_removed):
			_tree.node_removed.disconnect(_on_removed)
	for scene_id in _parked.keys():
		_free_scene(int(scene_id))
	_parked.clear()
	_lives.clear()
	_targets.clear()
	_tree = null


func _as_request(what: Variant) -> SpawnRequest:
	if what is SpawnRequest:
		var source := what as SpawnRequest
		var copy := SpawnRequest.of(source.what)
		copy.target = source.target
		copy.where = source.where
		copy.data = source.data
		return copy
	if what is Resource:
		return SpawnRequest.of(what as Resource)
	push_error("Spawn: spawn needs a PackedScene, a GDScript, a SpawnSpec or a SpawnRequest.")
	return null


func _is_prefab(value: Variant) -> bool:
	return value is PackedScene or value is GDScript


func _prefab_of_asked(asked: Resource) -> Resource:
	if asked is SpawnSpec:
		return (asked as SpawnSpec).prefab()
	return asked


func _run(request: SpawnRequest) -> Node:
	_ensure_tracking()
	var plan := _plan(request, true)
	if plan.is_empty():
		return null
	var asked := plan["asked"] as Resource
	var prefab := plan["prefab"] as Resource
	var script := plan["script"] as GDScript
	var target := plan["target"] as Node
	var data: Variant = plan["data"]
	var verdict := _admission(asked, script, target)
	match int(verdict["verdict"]):
		_REFUSED_CLASS:
			push_error("Spawn: %s does not accept %s." % [_name_of(target), _prefab_name(prefab, script)])
			return null
		_REFUSED_FULL, _REFUSED_GUARD:
			_publish_refused(asked, target, String(verdict["reason"]))
			return null
	var body := _acquire(prefab, script, target)
	if body == null:
		return null
	if request.where != null and not _place(body, target, request.where):
		_discard(body)
		return null
	var life := {
		"node": body,
		"prefab": prefab,
		"asked": asked,
		"script": script,
		"target": target,
		"data": data,
		"generation": _new_generation(),
		"pooled": _recyclable(script),
		"scene_id": _scene_id_of(target),
	}
	_arrive(body, target, data)
	if not is_instance_valid(body):
		return null
	_lives[body.get_instance_id()] = life
	target.add_child(body)
	if not is_instance_valid(body) or body.get_parent() != target:
		_lives.erase(body.get_instance_id())
		return null
	_call_spawn_hooks(body, data)
	_publish_spawned(body, target, asked, data)
	return body


func _plan(request: SpawnRequest, report: bool) -> Dictionary:
	var asked := request.what
	if asked == null:
		if report:
			push_error("Spawn: nothing to spawn.")
		return {}
	var prefab: Resource = asked
	var data: Variant = request.data
	if asked is SpawnSpec:
		prefab = (asked as SpawnSpec).prefab()
		if data == null:
			data = asked
	if prefab == null or not _is_prefab(prefab):
		if report:
			push_error("Spawn: %s has no PackedScene or GDScript to spawn." % _name_of(asked))
		return {}
	var script := _body_script(prefab)
	var target := request.target
	if target != null and not is_instance_valid(target):
		return {}
	if target == null:
		target = _find_target(script, report)
		if target == null:
			return {}
	return {
		"asked": asked,
		"prefab": prefab,
		"script": script,
		"target": target,
		"data": data,
	}


func _find_target(script: GDScript, report: bool) -> Node:
	var found: Array[Node] = []
	for id in _targets.keys():
		var node := _targets[id] as Node
		if node == null or not is_instance_valid(node):
			_targets.erase(id)
			continue
		if not node.is_inside_tree() or node.is_queued_for_deletion():
			continue
		if _accepts_script(node, script):
			found.append(node)
	if found.size() == 1:
		return found[0]
	if report:
		if found.is_empty():
			push_error("Spawn: no live @SpawnTarget accepts %s. Pass a parent." % _prefab_name(null, script))
		else:
			push_error("Spawn: %d live @SpawnTargets accept %s. Pass a parent." % [found.size(), _prefab_name(null, script)])
	return null


func _accepts_script(target: Node, script: GDScript) -> bool:
	var marks := _target_marks(target)
	if marks.is_empty():
		return false
	for mark in marks:
		if _script_accepts(script, mark.get("accepts")):
			return true
	return false


func _admission(asked: Resource, script: GDScript, target: Node) -> Dictionary:
	var marks := _target_marks(target)
	if not marks.is_empty():
		var accepted := false
		var room := false
		for mark in marks:
			if not _script_accepts(script, mark.get("accepts")):
				continue
			accepted = true
			var limit := int(mark.get("limit", 0))
			if limit <= 0 or _count_under(target, mark.get("accepts")) < limit:
				room = true
				break
		if not accepted:
			return {"verdict": _REFUSED_CLASS, "reason": ""}
		if not room:
			return {"verdict": _REFUSED_FULL, "reason": REASON_TARGET_FULL}
	for entry in _components_with("guards", target):
		var args: Array = entry["args"]
		if not _fits(args[0], asked) or not _fits(args[1], target):
			continue
		var result: Variant = (entry["instance"] as Object).call(entry["method"], asked, target)
		if typeof(result) != TYPE_BOOL:
			push_error("Spawn: %s.%s must return a bool." % [entry["owner"], entry["method"]])
			continue
		if not bool(result):
			return {"verdict": _REFUSED_GUARD, "reason": String(entry["reason"])}
	return {"verdict": _ADMIT, "reason": ""}


func _count_under(target: Node, accepts: Variant) -> int:
	var total := 0
	for life in _live_lives():
		if life["target"] != target:
			continue
		if _script_accepts(life["script"] as GDScript, accepts):
			total += 1
	return total


func _script_accepts(script: GDScript, accepts: Variant) -> bool:
	if accepts == null:
		return true
	var wanted := accepts as GDScript
	if wanted == null:
		return true
	var current := script
	while current != null:
		if current == wanted:
			return true
		current = current.get_base_script()
	return false


func _acquire(prefab: Resource, script: GDScript, target: Node) -> Node:
	if _recyclable(script):
		var waiting := _waiting(_scene_id_of(target), prefab)
		while not waiting.is_empty():
			var node := waiting.pop_back() as Node
			if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
				continue
			if node.has_meta(_MODE):
				node.process_mode = int(node.get_meta(_MODE)) as Node.ProcessMode
				node.remove_meta(_MODE)
			if node is CanvasItem and node.has_meta(_SHOWN):
				(node as CanvasItem).visible = bool(node.get_meta(_SHOWN))
				node.remove_meta(_SHOWN)
			node.remove_meta(_PARKED)
			return node
	return _make(prefab)


func _make(prefab: Resource) -> Node:
	if prefab is PackedScene:
		var node := (prefab as PackedScene).instantiate()
		if node == null:
			push_error("Spawn: %s did not instantiate." % prefab.resource_path)
		return node
	var script := prefab as GDScript
	if script == null or not script.can_instantiate():
		push_error("Spawn: %s cannot be constructed." % _name_of(prefab))
		return null
	var made: Variant = script.new()
	if not (made is Node):
		push_error("Spawn: %s is not a Node." % _name_of(prefab))
		if made is Object and not (made is RefCounted):
			(made as Object).free()
		return null
	return made as Node


func _discard(node: Node) -> void:
	if node != null and is_instance_valid(node) and node.get_parent() == null:
		node.free()


func _place(body: Node, parent: Node, where: Variant) -> bool:
	match typeof(where):
		TYPE_VECTOR2:
			var item := body as Node2D
			if item == null:
				push_error("Spawn: a Vector2 needs a Node2D body.")
				return false
			item.position = _global_2d(parent).affine_inverse() * (where as Vector2)
		TYPE_TRANSFORM2D:
			var item := body as Node2D
			if item == null:
				push_error("Spawn: a Transform2D needs a Node2D body.")
				return false
			item.transform = _global_2d(parent).affine_inverse() * (where as Transform2D)
		TYPE_VECTOR3:
			var item := body as Node3D
			if item == null:
				push_error("Spawn: a Vector3 needs a Node3D body.")
				return false
			item.position = _global_3d(parent).affine_inverse() * (where as Vector3)
		TYPE_TRANSFORM3D:
			var item := body as Node3D
			if item == null:
				push_error("Spawn: a Transform3D needs a Node3D body.")
				return false
			item.transform = _global_3d(parent).affine_inverse() * (where as Transform3D)
		_:
			push_error("Spawn: where is a Vector2, Vector3, Transform2D or Transform3D.")
			return false
	return true


func _global_2d(parent: Node) -> Transform2D:
	var current := parent
	while current != null:
		if current is CanvasItem and current.is_inside_tree():
			return (current as CanvasItem).get_global_transform()
		current = current.get_parent()
	return Transform2D.IDENTITY


func _global_3d(parent: Node) -> Transform3D:
	var current := parent
	while current != null:
		if current is Node3D and current.is_inside_tree():
			return (current as Node3D).global_transform
		current = current.get_parent()
	return Transform3D.IDENTITY


func _arrive(body: Node, target: Node, data: Variant) -> void:
	for entry in _components_with("handlers", target):
		var args: Array = entry["args"]
		if not _fits(args[0], body) or not _fits(args[1], target):
			continue
		if args.size() == 3:
			if not _fits(args[2], data):
				continue
			(entry["instance"] as Object).call(entry["method"], body, target, data)
		else:
			(entry["instance"] as Object).call(entry["method"], body, target)


func _call_spawn_hooks(body: Node, data: Variant) -> void:
	for node in _tree_of(body):
		var script := node.get_script() as GDScript
		if script == null:
			continue
		for hook in _script_marks(script)["spawn"]:
			if int(hook["argc"]) == 0:
				node.call(hook["method"])
			else:
				node.call(hook["method"], data)


func _end(node: Node) -> void:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	var id := node.get_instance_id()
	var life: Dictionary = _lives.get(id, {})
	if life.is_empty():
		if node.has_meta(_PARKED):
			return
		_end_placed(node)
		return
	node.set_meta(_PARKED, true)
	for other in _live_lives():
		var inner := other["node"] as Node
		if inner != node and node.is_ancestor_of(inner):
			_end(inner)
	_call_despawn_hooks(node)
	_lives.erase(id)
	_publish_despawned(node, life["target"] as Node, life["asked"] as Resource)
	if bool(life["pooled"]) and _pooling_on() and is_instance_valid(node):
		_stand_down(node)
		_park.call_deferred(node, life["prefab"], int(life["scene_id"]), life["script"])
	elif is_instance_valid(node):
		node.queue_free()


func _end_placed(node: Node) -> void:
	node.set_meta(_PARKED, true)
	_call_despawn_hooks(node)
	_publish_despawned(node, node.get_parent(), null)
	if is_instance_valid(node):
		node.queue_free()


func _call_despawn_hooks(body: Node) -> void:
	var nodes := _tree_of(body)
	nodes.reverse()
	for node in nodes:
		var script := node.get_script() as GDScript
		if script == null:
			continue
		for hook in _script_marks(script)["despawn"]:
			node.call(hook["method"])


func _tree_of(body: Node) -> Array[Node]:
	var found: Array[Node] = []
	_collect(body, body, found)
	return found


func _collect(root: Node, node: Node, found: Array[Node]) -> void:
	if node != root and node.has_meta(_PARKED):
		return
	found.append(node)
	for child in node.get_children():
		_collect(root, child, found)


func _stand_down(node: Node) -> void:
	node.set_meta(_MODE, int(node.process_mode))
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CanvasItem:
		node.set_meta(_SHOWN, (node as CanvasItem).visible)
		(node as CanvasItem).visible = false


func _park(node: Node, prefab: Resource, scene_id: int, script: GDScript) -> void:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	var waiting := _waiting(scene_id, prefab)
	var cap := _cap_of(script)
	if cap > 0 and waiting.size() >= cap:
		node.free()
		return
	waiting.append(node)


func _waiting(scene_id: int, prefab: Resource) -> Array:
	var bucket: Dictionary = _parked.get(scene_id, {})
	if not bucket.has(prefab):
		bucket[prefab] = []
		_parked[scene_id] = bucket
	return bucket[prefab]


func _free_scene(scene_id: int) -> void:
	var bucket: Dictionary = _parked.get(scene_id, {})
	for prefab in bucket:
		for node in bucket[prefab]:
			if node != null and is_instance_valid(node):
				(node as Node).free()
	_parked.erase(scene_id)


func _scene_id_of(node: Node) -> int:
	var current := node
	while current != null:
		if String(current.scene_file_path) != "":
			return current.get_instance_id()
		current = current.get_parent()
	if _tree != null and _tree.root != null:
		return _tree.root.get_instance_id()
	return 0


func _pooling_on() -> bool:
	return settings == null or settings.pooling


func _recyclable(script: GDScript) -> bool:
	if script == null or not _pooling_on():
		return false
	return bool(_script_marks(script)["pooled"])


func _cap_of(script: GDScript) -> int:
	if script == null:
		return 0
	var limit := int(_script_marks(script)["limit"])
	if limit > 0:
		return limit
	if settings != null and settings.default_limit > 0:
		return settings.default_limit
	return 0


func _new_generation() -> int:
	_next_generation += 1
	return _next_generation


func _live_lives() -> Array:
	var found: Array = []
	for id in _lives.keys():
		var life: Dictionary = _lives[id]
		var node := life["node"] as Node
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			_lives.erase(id)
			continue
		found.append(life)
	return found


func _body_script(prefab: Resource) -> GDScript:
	if prefab is GDScript:
		return prefab as GDScript
	if _scene_scripts.has(prefab):
		return _scene_scripts[prefab] as GDScript
	var script: GDScript = null
	var state := (prefab as PackedScene).get_state()
	while state != null and script == null:
		if state.get_node_count() > 0:
			for index in state.get_node_property_count(0):
				if state.get_node_property_name(0, index) == &"script":
					script = state.get_node_property_value(0, index) as GDScript
					break
		state = state.get_base_scene_state()
	_scene_scripts[prefab] = script
	return script


func _on_delay(weak: WeakRef, generation_then: int) -> void:
	var node := weak.get_ref() as Node
	if node == null:
		return
	if generation_then != 0 and generation(node) != generation_then:
		return
	_end(node)


func _ensure_tracking() -> void:
	if _tree != null:
		return
	_tree = Engine.get_main_loop() as SceneTree
	if _tree == null:
		return
	_tree.node_added.connect(_on_added)
	_tree.node_removed.connect(_on_removed)
	if _tree.root != null:
		_walk(_tree.root)


func _walk(node: Node) -> void:
	_on_added(node)
	for child in node.get_children():
		_walk(child)


func _on_added(node: Node) -> void:
	var script := node.get_script() as GDScript
	if script == null:
		return
	if not (_script_marks(script)["targets"] as Array).is_empty():
		_targets[node.get_instance_id()] = node


func _on_removed(node: Node) -> void:
	var id := node.get_instance_id()
	_targets.erase(id)
	if _parked.has(id):
		_free_scene(id)


func _target_marks(target: Node) -> Array:
	var script := target.get_script() as GDScript
	if script == null:
		return []
	return _script_marks(script)["targets"]


func _components_with(kind: String, from_node: Node) -> Array:
	var found: Array = []
	if wiring == null:
		return found
	for definition in wiring.products(from_node):
		var script := (definition as ComponentDefinition).type
		var entries: Array = _script_marks(script)[kind]
		if entries.is_empty():
			continue
		var instance := wiring.instance_of(definition, from_node)
		if instance == null:
			continue
		for entry in entries:
			var copy: Dictionary = (entry as Dictionary).duplicate()
			copy["instance"] = instance
			found.append(copy)
	return found


func _script_marks(script: GDScript) -> Dictionary:
	if _marks.has(script):
		return _marks[script]
	var marks := {
		"spawn": [],
		"despawn": [],
		"handlers": [],
		"guards": [],
		"targets": [],
		"pooled": false,
		"limit": 0,
	}
	_marks[script] = marks
	var current := script
	while current != null:
		var bucket := {"marks": marks, "script": current, "origin": script}
		AnnotationUtils.for_each_annotation_initialized(OnSpawn, current, _take_spawn_hook.bind(bucket))
		AnnotationUtils.for_each_annotation_initialized(OnDespawn, current, _take_despawn_hook.bind(bucket))
		AnnotationUtils.for_each_annotation_initialized(SpawnHandler, current, _take_handler.bind(bucket))
		AnnotationUtils.for_each_annotation_initialized(SpawnGuard, current, _take_guard.bind(bucket))
		AnnotationUtils.for_each_annotation_initialized(SpawnTarget, current, _take_target.bind(bucket))
		var pooled: Variant = AnnotationUtils.get_annotation_initialized(current, Pooled)
		if pooled is Object and not bool(marks["pooled"]):
			marks["pooled"] = not AnnotationUtils.has_annotation(current, Component)
			marks["limit"] = int((pooled as Object).get("limit"))
		current = current.get_base_script()
	return marks


func _take_spawn_hook(_annotation: Object, target: Object, bucket: Dictionary) -> void:
	var info := target as FunctionInfo
	if info == null or info.is_static:
		return
	var args := _method_args(bucket["script"], info.name)
	if args.size() > 1:
		push_error("Spawn: %s.%s must take the spawn data or nothing." % [_name_of(bucket["script"]), info.name])
		return
	_remember(bucket["marks"]["spawn"], {"method": StringName(info.name), "argc": args.size()})


func _take_despawn_hook(_annotation: Object, target: Object, bucket: Dictionary) -> void:
	var info := target as FunctionInfo
	if info == null or info.is_static:
		return
	if _method_args(bucket["script"], info.name).size() != 0:
		push_error("Spawn: %s.%s must take nothing." % [_name_of(bucket["script"]), info.name])
		return
	_remember(bucket["marks"]["despawn"], {"method": StringName(info.name), "argc": 0})


func _take_handler(_annotation: Object, target: Object, bucket: Dictionary) -> void:
	var info := target as FunctionInfo
	if info == null or info.is_static:
		return
	var args := _method_args(bucket["script"], info.name)
	if args.size() < 2 or args.size() > 3:
		push_error("Spawn: %s.%s must take the body, the target and optionally the data." % [_name_of(bucket["script"]), info.name])
		return
	_remember(bucket["marks"]["handlers"], {
		"method": StringName(info.name),
		"args": args,
		"owner": _name_of(bucket["origin"]),
	})


func _take_guard(annotation: Object, target: Object, bucket: Dictionary) -> void:
	var info := target as FunctionInfo
	if info == null or info.is_static:
		return
	var args := _method_args(bucket["script"], info.name)
	if args.size() != 2:
		push_error("Spawn: %s.%s must take what is asked for and the target." % [_name_of(bucket["script"]), info.name])
		return
	_remember(bucket["marks"]["guards"], {
		"method": StringName(info.name),
		"args": args,
		"owner": _name_of(bucket["origin"]),
		"reason": String(annotation.get("reason")),
	})


func _take_target(annotation: Object, target: Object, bucket: Dictionary) -> void:
	if not (target is ScriptInfo):
		return
	(bucket["marks"]["targets"] as Array).append({
		"accepts": annotation.get("accepts"),
		"limit": int(annotation.get("limit")),
	})


func _remember(list: Array, entry: Dictionary) -> void:
	for item in list:
		if item["method"] == entry["method"]:
			return
	list.append(entry)


func _method_args(script: GDScript, method: Variant) -> Array:
	for info in script.get_script_method_list():
		if String(info.get("name", "")) == String(method):
			return info.get("args", [])
	return []


func _fits(argument: Dictionary, value: Variant) -> bool:
	var type_code := int(argument.get("type", TYPE_NIL))
	if type_code == TYPE_NIL:
		return true
	if type_code != TYPE_OBJECT:
		return typeof(value) == type_code
	if not (value is Object) or value == null:
		return false
	var label := String(argument.get("class_name", ""))
	if label.is_empty() or label == "Object":
		return true
	var script := (value as Object).get_script() as GDScript
	while script != null:
		if String(script.get_global_name()) == label:
			return true
		script = script.get_base_script()
	return (value as Object).is_class(label)


func _name_of(thing: Variant) -> String:
	if thing == null:
		return "?"
	var script := thing as GDScript
	if script == null and thing is Object:
		script = (thing as Object).get_script() as GDScript
	while script != null:
		var label := String(script.get_global_name())
		if not label.is_empty():
			return label
		script = script.get_base_script()
	if thing is Resource and not (thing as Resource).resource_path.is_empty():
		return (thing as Resource).resource_path.get_file()
	if thing is Node:
		return String((thing as Node).name)
	return "?"


func _prefab_name(prefab: Resource, script: GDScript) -> String:
	if script != null:
		return _name_of(script)
	return _name_of(prefab)


func _publish_spawned(body: Node, target: Node, asked: Resource, data: Variant) -> void:
	if events == null:
		return
	var event := Spawned.new()
	event.body = body
	event.target = target
	event.what = asked
	event.data = data
	events.publish(event, target)


func _publish_despawned(body: Node, target: Node, asked: Resource) -> void:
	if events == null:
		return
	var event := Despawned.new()
	event.body = body
	event.target = target
	event.what = asked
	events.publish(event, target)


func _publish_refused(asked: Resource, target: Node, reason: String) -> void:
	if events == null:
		return
	var event := SpawnRefused.new()
	event.what = asked
	event.target = target
	event.reason = reason
	events.publish(event, target)
