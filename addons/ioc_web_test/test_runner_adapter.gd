class_name TestRunnerAdapter
extends RefCounted

## Host port for WebTestRunner. GUT is one implementation.


func scene_tree() -> SceneTree:
	return null


func fail(message: String) -> void:
	push_error(message)


func make_double(_type: GDScript) -> Object:
	return null


func stub_supported() -> bool:
	return false


func current_method() -> String:
	return ""
