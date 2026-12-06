@Aspect
@Component
class_name AuthorityAspect
extends RefCounted

## Gates @ServerOnly methods. Non-authority Nodes skip the body and return a
## typed default so woven proxies with int/String/… returns stay legal.
## Non-Node targets are refused — authority lives on Node.


@Around(ServerOnly)
func gate(join: ProceedingJoinPoint) -> Variant:
	if join == null or join.target == null:
		return null
	if not (join.target is Node):
		push_error("ServerOnly: %s.%s needs a Node target for multiplayer authority." % [
			_type_name(join.target),
			join.method,
		])
		return _default_return(join.target, join.method)
	var node := join.target as Node
	if not node.is_multiplayer_authority():
		return _default_return(node, join.method)
	return join.proceed()


func _default_return(target: Object, method: StringName) -> Variant:
	for info in target.get_method_list():
		if info.get("name", &"") != method:
			continue
		var returned: Variant = info.get("return", {})
		if typeof(returned) != TYPE_DICTIONARY:
			return null
		var type_id := int(returned.get("type", TYPE_NIL))
		var usage := int(returned.get("usage", 0))
		if type_id == TYPE_NIL and (usage & PROPERTY_USAGE_NIL_IS_VARIANT) == 0:
			return null
		return _default_for_type(type_id)
	return null


func _default_for_type(type_id: int) -> Variant:
	match type_id:
		TYPE_BOOL:
			return false
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_STRING, TYPE_STRING_NAME:
			return ""
		TYPE_VECTOR2:
			return Vector2.ZERO
		TYPE_VECTOR2I:
			return Vector2i.ZERO
		TYPE_VECTOR3:
			return Vector3.ZERO
		TYPE_VECTOR3I:
			return Vector3i.ZERO
		TYPE_COLOR:
			return Color()
		TYPE_ARRAY:
			return []
		TYPE_DICTIONARY:
			return {}
		TYPE_OBJECT, TYPE_NIL:
			return null
	return null


func _type_name(target: Object) -> String:
	var script := target.get_script() as GDScript
	while script != null:
		var label := String(script.get_global_name())
		if not label.is_empty():
			return label
		script = script.get_base_script()
	return "?"
