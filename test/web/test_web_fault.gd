extends GutTest


func test_web_fault_writes_error_json() -> void:
	var registry := MappingRegistry.new()
	var api := FaultApi.new()
	for row in MappingCompiler.new().compile(FaultApi, api):
		registry.add(row)
	var client := HttpTestClient.new(Dispatcher.new(registry))
	var result := client.get_request("/fault/boom").exchange()
	assert_eq(result.response.status, 422)
	var body: Dictionary = result.json()
	assert_eq(String(body.get("message", "")), "bad player")


func test_fault_handler_maps_the_body() -> void:
	var registry := MappingRegistry.new()
	var api := FaultApi.new()
	for row in MappingCompiler.new().compile(FaultApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var advice := FaultAdvice.new()
	dispatcher.add_fault_handler(advice, &"map_fault")
	var client := HttpTestClient.new(dispatcher)
	var result := client.get_request("/fault/boom").exchange()
	assert_eq(result.response.status, 422)
	var body: Dictionary = result.json()
	assert_true(bool(body.get("handled", false)))
	assert_eq(String(body.get("message", "")), "bad player")
