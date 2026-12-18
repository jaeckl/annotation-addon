@WebIntegrationTest
class_name IntegrationPlayerApiTest
extends WebTest

@Inject var http: HttpTestClient


func before_each() -> void:
	ProjectSettings.set_setting("web/test_fixtures", "true")
	super.before_each()


func after_each() -> void:
	await super.after_each()
	ProjectSettings.set_setting("web/test_fixtures", null)


func test_real_service_answers_through_the_client() -> void:
	http.get_request("/api/players/p1").expect_status(200).expect_json("name", "Bea")
	assert_eq(http.exchange().response.status, 200)
