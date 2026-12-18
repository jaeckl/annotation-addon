extends GutTest

var dispatcher: Dispatcher


func before_each() -> void:
	var api := CorsApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(CorsApi, api):
		registry.add(row)
	dispatcher = Dispatcher.new(registry)


func test_preflight_options_returns_204_with_allow_headers() -> void:
	var client := HttpTestClient.new(dispatcher)
	var result := client.options("/cors/ping") \
		.header("Origin", "https://app.example") \
		.header("Access-Control-Request-Method", "POST") \
		.header("Access-Control-Request-Headers", "content-type") \
		.exchange()
	assert_eq(result.response.status, 204)
	assert_eq(result.response.get_header("access-control-allow-origin"), "https://app.example")
	assert_true(result.response.get_header("access-control-allow-methods").find("POST") != -1)
	assert_true(result.response.get_header("access-control-allow-headers").find("content-type") != -1)


func test_actual_get_copies_allow_origin() -> void:
	var client := HttpTestClient.new(dispatcher)
	var result := client.get_request("/cors/ping").header("Origin", "https://app.example").exchange()
	assert_eq(result.response.status, 200)
	assert_eq(result.response.get_header("access-control-allow-origin"), "https://app.example")


func test_disallowed_origin_gets_no_cors_header() -> void:
	var client := HttpTestClient.new(dispatcher)
	var result := client.get_request("/cors/ping").header("Origin", "https://evil.example").exchange()
	assert_eq(result.response.status, 200)
	assert_eq(result.response.get_header("access-control-allow-origin"), "")
