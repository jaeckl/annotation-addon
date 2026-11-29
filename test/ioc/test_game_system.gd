extends GutTest

## @GameSystem meta-composes Component + RunScope + Eager.


var box: IOCContainer
var runs: Runs


func before_each() -> void:
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	runs = box.resolve(Runs) as Runs


func after_each() -> void:
	if runs != null and runs.is_open():
		runs.end()
	if box != null:
		box.shutdown()
	box = null
	runs = null


func test_game_system_script_carries_meta_marks() -> void:
	assert_true(AnnotationUtils.has_annotation(GameSystemProbe, Component), "meta Component")
	assert_true(AnnotationUtils.has_annotation(GameSystemProbe, RunScope), "meta RunScope")
	assert_true(AnnotationUtils.has_annotation(GameSystemProbe, Eager), "meta Eager")
	assert_true(AnnotationUtils.has_annotation(GameSystemProbe, GameSystem), "direct GameSystem")


func test_game_system_resolves_in_a_run() -> void:
	assert_true(runs.start())
	var probe := box.resolve(GameSystemProbe) as GameSystemProbe
	assert_not_null(probe)
	assert_true(probe.ready_mark)


func test_game_system_annotation_type_is_not_a_product() -> void:
	assert_null(box.resolve(GameSystem), "annotation type skipped")
	assert_engine_error("IOC: no component for GameSystem")
