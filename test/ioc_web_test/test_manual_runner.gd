@WebSliceTest(controllers=[WebPlayerApi])
extends GutTest

var web: WebTestRunner
@Inject var http: HttpTestClient
@MockProduct var players: WebPlayerService


func before_each() -> void:
	ProjectSettings.set_setting("web/test_fixtures", "true")
	web = WebTestRunner.new()
	web.start(self, GutTestAdapter.new(self))
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1:
			err.handled = true


func after_each() -> void:
	if web != null:
		web.stop(self)
	web = null
	ProjectSettings.set_setting("web/test_fixtures", null)
	await get_tree().process_frame


func test_explicit_runner_fills_the_client() -> void:
	assert_not_null(players)
	stub(players, "find").to_return({"id": "p2", "name": "Ada"})
	http.get_request("/api/players/p2").expect_status(200).expect_json("name", "Ada")
	assert_eq(http.exchange().response.status, 200)
