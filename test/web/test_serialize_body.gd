extends GutTest

var _dispatcher: Dispatcher


func before_each() -> void:
	var api := DtoApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(DtoApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var mapper := Mapper.new()
	mapper.codec = JsonCodec.new()
	var codec := MapperWebJsonCodec.new()
	codec.mapper = mapper
	dispatcher.codec = codec
	_dispatcher = dispatcher


func test_object_body_round_trip() -> void:
	var client := HttpTestClient.new(_dispatcher)
	client.post("/dto").body({"id": "p1", "name": "Bea"})
	assert_eq(client.exchange().response.status, 201)
	var body: Dictionary = client.exchange().json()
	assert_eq(String(body.get("id", "")), "p1")
	assert_eq(String(body.get("name", "")), "Bea")
	assert_false(body.has("_type"))


func test_object_return_has_no_root_type() -> void:
	var client := HttpTestClient.new(_dispatcher)
	assert_eq(client.get_request("/dto/sample").exchange().response.status, 200)
	var body: Dictionary = client.exchange().json()
	assert_eq(String(body.get("name", "")), "Bea")
	assert_false(body.has("_type"))


func test_validation_failure_is_400_with_violations() -> void:
	var client := HttpTestClient.new(_dispatcher)
	client.post("/dto").body({"id": "p1", "name": ""})
	assert_eq(client.exchange().response.status, 400)
	var body: Dictionary = client.exchange().json()
	assert_true(body.has("violations"))
	assert_gt((body.get("violations") as Array).size(), 0)
