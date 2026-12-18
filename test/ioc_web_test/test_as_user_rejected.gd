@WebSliceTest(controllers=[FaultApi])
@AsUser(name="bea", roles=["admin"])
extends GutTest

## Kept for coverage of the explicit runner path with @AsUser.


var web: WebTestRunner
@Inject var http: HttpTestClient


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


func test_as_user_fills_the_client_principal() -> void:
	assert_not_null(http)
	assert_not_null(http.principal)
	assert_eq(http.principal.name, "bea")
	http.get_request("/fault/who").expect_status(200).expect_json("name", "bea")
	assert_eq(http.exchange().response.status, 200)
