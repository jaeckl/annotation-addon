@WebSliceTest(controllers=[WebPlayerApi])
class_name SlicePlayerApiTest
extends WebTest

@Inject var http: HttpTestClient
@MockProduct var players: WebPlayerService


func before_each() -> void:
	ProjectSettings.set_setting("web/test_fixtures", "true")
	super.before_each()


func after_each() -> void:
	await super.after_each()
	ProjectSettings.set_setting("web/test_fixtures", null)


func test_mock_product_is_the_controller_collaborator() -> void:
	assert_not_null(players)
	stub(players, "find").to_return({"id": "p1", "name": "Mock"})
	http.get_request("/api/players/p1").expect_status(200).expect_json("name", "Mock")
	assert_eq(http.exchange().response.status, 200)


func test_unlisted_path_is_404() -> void:
	http.get_request("/echo/p1").expect_status(404)
	assert_eq(http.exchange().response.status, 404)
