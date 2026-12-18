@ActiveFeatures(["web_slice_probe"])
@TestProperty(key="web/probe", value="yes")
@WebSliceTest(controllers=[WebPlayerApi, WebFeatureApi, WebPropertyApi])
@Import([WebPlayerService])
class_name SliceMarksTest
extends WebTest

@Inject var http: HttpTestClient
@MockProduct(stub=WebPlayerStub) var players: WebPlayerService


func test_hand_stub_answers_the_controller() -> void:
	assert_not_null(players)
	http.get_request("/api/players/p1").expect_status(200).expect_json("name", "Stub")
	assert_eq(http.exchange().response.status, 200)


func test_active_feature_and_test_property_load_their_controllers() -> void:
	http.get_request("/feature").expect_status(200).expect_json("feature", true)
	http.get_request("/probe").expect_status(200).expect_json("probe", true)
	assert_eq(http.exchange().response.status, 200)
