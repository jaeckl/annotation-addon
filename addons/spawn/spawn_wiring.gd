@Component
class_name SpawnWiring
extends ContainerHook

## Gives the Spawner a way to find the components that carry @SpawnHandler,
## @SpawnGuard and @Spawns methods. The container sets container when it
## resolves this hook.


## Products visible from from_node, skipping those that cannot be built now:
## a run product while no run is open, and a scene product with no scene.
func products(from_node: Node) -> Array:
	if container == null:
		return []
	var found: Array = []
	var scene := _has_scene(from_node)
	for item in container.visible_products(from_node):
		var definition := item as ComponentDefinition
		if definition == null or definition.type == null:
			continue
		if definition.run and not container.is_run_open():
			continue
		if definition.scene and not scene:
			continue
		found.append(definition)
	return found


func instance_of(definition: ComponentDefinition, from_node: Node) -> Object:
	if container == null:
		return null
	return container.product_of(definition, from_node)


func _has_scene(node: Node) -> bool:
	var current := node
	if current == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			current = tree.current_scene
	while current != null:
		if String(current.scene_file_path) != "":
			return true
		current = current.get_parent()
	return false
