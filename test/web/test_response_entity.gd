extends GutTest


func test_response_entity_sets_status_body_and_headers() -> void:
	var api := EntityApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(EntityApi, api):
		registry.add(row)
	var client := HttpTestClient.new(Dispatcher.new(registry))
	assert_eq(_status(client.get_request("/entity/ok")), 200)
	assert_eq(String((client.exchange().json() as Dictionary).get("hello", "")), "world")
	assert_eq(_status(client.get_request("/entity/created")), 201)
	assert_eq(client.exchange().response.get_header("location"), "/entity/1")
	assert_eq(_status(client.get_request("/entity/empty")), 204)


func _status(client: HttpTestClient) -> int:
	return client.exchange().response.status
