@WebSliceTest(controllers=[WebPlayerApi])
@AsUser(name="bea")
extends GutTest

## Startup rejection happens in before_each on WebTest, before GUT tracks
## errors. This script calls the runner inside the test method.


class QuietAdapter extends TestRunnerAdapter:
	var tree: SceneTree
	var failed: String = ""

	func scene_tree() -> SceneTree:
		return tree

	func fail(message: String) -> void:
		failed = message


func test_as_user_is_rejected_until_filters_exist() -> void:
	var adapter := QuietAdapter.new()
	adapter.tree = get_tree()
	var runner := WebTestRunner.new()
	runner.start(self, adapter)
	assert_push_error("Web: @AsUser and @AsAnonymous need filters")
	assert_true(adapter.failed.find("@AsUser") != -1, adapter.failed)
	runner.stop(self)
