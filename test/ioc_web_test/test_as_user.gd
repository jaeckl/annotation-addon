@WebSliceTest(controllers=[FaultApi])
@AsUser(name="bea", roles=["admin"])
class_name AsUserTest
extends WebTest

@Inject var http: HttpTestClient


func test_class_as_user_sets_principal() -> void:
	assert_not_null(http.principal)
	assert_eq(http.principal.name, "bea")
	http.get_request("/fault/who").expect_status(200).expect_json("name", "bea")
	assert_eq(http.exchange().response.status, 200)


@AsAnonymous
func test_method_as_anonymous_clears_principal() -> void:
	assert_null(http.principal)
	http.get_request("/fault/who").expect_status(200).expect_json("name", "")
	assert_eq(http.exchange().response.status, 200)
