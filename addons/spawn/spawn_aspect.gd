@Aspect
@Component
class_name SpawnAspect
extends RefCounted

## Turns a @Spawns method into a decider. The method returns what should
## spawn. The aspect hands that to the Spawner and the caller receives null,
## so a trigger such as @EventListener has nothing to publish.

@Inject var spawner: Spawner


@Around(Spawns)
func decide(join: ProceedingJoinPoint) -> Variant:
	var result: Variant = join.proceed()
	var label := "%s.%s" % [_label(join.target), join.method]
	spawner.accept(result, label)
	return null


func _label(target: Object) -> String:
	if target == null:
		return "?"
	var script := target.get_script() as GDScript
	while script != null:
		var name := String(script.get_global_name())
		if not name.is_empty():
			return name
		script = script.get_base_script()
	return "?"
