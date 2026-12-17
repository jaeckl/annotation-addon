extends GutTest

var api: EchoApi
var registry: MappingRegistry
var dispatcher: Dispatcher


func before_each() -> void:
	api = EchoApi.new()
	registry = MappingRegistry.new()
	var compiler := MappingCompiler.new()
	for row in compiler.compile(EchoApi, api):
		registry.add(row)
	dispatcher = Dispatcher.new(registry)


func test_path_query_and_body_round_trip() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.get_request("/echo/p1")), 200)
	assert_eq(String((client.exchange().json() as Dictionary).get("id", "")), "p1")
	assert_eq(_status(client.get_request("/echo").param("limit", "4")), 200)
	assert_eq(int((client.exchange().json() as Array)[0]), 4)
	assert_eq(_status(client.post("/echo").body({"name": "Bea"})), 200)
	assert_eq(String((client.exchange().json() as Dictionary).get("name", "")), "Bea")


func test_a_null_dictionary_is_404_and_void_is_204() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.get_request("/echo/missing")), 404)
	assert_eq(_status(client.get_request("/echo/void")), 204)


func test_a_missing_content_type_is_415() -> void:
	var request := WebRequest.new()
	request.method = "POST"
	request.path = "/echo"
	request.body = "{\"name\":\"Bea\"}".to_utf8_buffer()
	var response := dispatcher.handle(request)
	assert_eq(response.status, 415)


func test_a_bad_int_query_is_400() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.get_request("/echo").param("limit", "nope")), 400)


func test_an_unknown_route_is_404_and_a_wrong_verb_is_405() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.get_request("/nope")), 404)
	assert_eq(_status(client.delete("/echo")), 405)


func test_header_status_and_accept() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.get_request("/echo/header").header("X-Token", "abc")), 200)
	assert_eq(String((client.exchange().json() as Dictionary).get("token", "")), "abc")
	assert_eq(_status(client.get_request("/echo/header")), 400)
	assert_eq(_status(client.get_request("/echo/created")), 201)
	assert_eq(_status(client.get_request("/echo/p1").header("Accept", "application/xml")), 406)
	assert_eq(_status(client.get_request("/echo/p1").header("Accept", "application/json")), 200)


func test_in_process_transport_dispatches_without_a_port() -> void:
	var transport := InProcessHttpTransport.new(dispatcher)
	assert_eq(transport.listen("127.0.0.1", 0), OK)
	var request := WebRequest.new()
	request.method = "GET"
	request.path = "/echo/p1"
	var response := transport.handle(request)
	assert_eq(response.status, 200)
	assert_eq(String((JSON.parse_string(response.body_text()) as Dictionary).get("id", "")), "p1")


func _status(client: HttpTestClient) -> int:
	return client.exchange().response.status
