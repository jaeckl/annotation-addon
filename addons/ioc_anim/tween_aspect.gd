@Aspect
@Component
class_name TweenAspect
extends RefCounted

## Thin IoC bridge: plays @TweenPlay recipes through AnimBinder.

var binder: AnimBinder = AnimBinder.new()


@Around(TweenPlay)
func play_tween(join: ProceedingJoinPoint) -> Variant:
	if join == null or join.target == null:
		return null
	if not (join.target is Node):
		push_error("Anim: %s.%s is @TweenPlay and is not a Node." % [_type_name(join.target), join.method])
		return join.proceed()
	binder.play(join.target as Node, join.method)
	return join.proceed()


func _type_name(target: Object) -> String:
	var script := target.get_script() as GDScript if target != null else null
	if script != null:
		var label := String(script.get_global_name())
		if not label.is_empty():
			return label
	return "?"
