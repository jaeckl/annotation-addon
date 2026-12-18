extends GutTest


func test_principal_parameter_binds_from_exchange() -> void:
	var api := PrincipalApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(PrincipalApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var exchange := WebExchange.new()
	exchange.request.method = "GET"
	exchange.request.path = "/whoami"
	exchange.set_attribute("principal", WebPrincipal.new("Bea", ["admin"]))
	dispatcher.dispatch(exchange)
	assert_eq(exchange.response.status, 200)
	var parsed: Variant = JSON.parse_string(exchange.response.body_text())
	assert_eq(String((parsed as Dictionary).get("name", "")), "Bea")
