class_name GutTestAdapter
extends TestRunnerAdapter

## The only runner adapter in v1. make_double calls GutTest.double, not partial_double.
var _test: GutTest


func _init(test: GutTest = null) -> void:
	_test = test


func scene_tree() -> SceneTree:
	if _test == null:
		return null
	return _test.get_tree()


func fail(message: String) -> void:
	if _test != null:
		_test.fail_test(message)
	else:
		push_error(message)


func make_double(type: GDScript) -> Object:
	if _test == null or type == null:
		return null
	var made: Variant = _test.double(type)
	# This GUT build returns the doubled script. The stand-in is one instance.
	if made is GDScript:
		return (made as GDScript).new()
	return made as Object


func stub_supported() -> bool:
	return _test != null


func current_method() -> String:
	if _test == null or _test.gut == null:
		return ""
	var current: Object = _test.gut.get_current_test_object()
	if current == null:
		return ""
	return String(current.name)
