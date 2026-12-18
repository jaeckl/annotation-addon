extends GutTest


func test_request_id_filter_sets_response_header() -> void:
	var registry := MappingRegistry.new()
	var api := EchoApi.new()
	for row in MappingCompiler.new().compile(EchoApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	dispatcher.set_filters([RequestIdFilter.new()])
	var client := HttpTestClient.new(dispatcher)
	var result := client.get_request("/echo/p1").exchange()
	assert_eq(result.response.status, 200)
	assert_false(result.response.get_header("x-request-id").is_empty())


func test_localhost_only_filter_rejects_remote() -> void:
	var registry := MappingRegistry.new()
	var api := EchoApi.new()
	for row in MappingCompiler.new().compile(EchoApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	dispatcher.set_filters([LocalhostOnlyFilter.new()])
	var client := HttpTestClient.new(dispatcher)
	var denied := client.get_request("/echo/p1").remote_address("8.8.8.8").exchange()
	assert_eq(denied.response.status, 403)
	var allowed := client.get_request("/echo/p1").remote_address("127.0.0.1").exchange()
	assert_eq(allowed.response.status, 200)
