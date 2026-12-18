extends GutTest


func test_openapi_lists_get_and_path_params() -> void:
	var api := EchoApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(EchoApi, api):
		registry.add(row)
	var doc := OpenApiGenerator.new().build(registry, "Echo", "2.0.0")
	assert_eq(String(doc.get("openapi", "")), "3.0.3")
	assert_eq(String((doc.get("info", {}) as Dictionary).get("title", "")), "Echo")
	var paths: Dictionary = doc.get("paths", {})
	assert_true(paths.has("/echo/{id}"))
	var get_op: Dictionary = (paths["/echo/{id}"] as Dictionary).get("get", {})
	assert_eq(String(get_op.get("operationId", "")).find("EchoApi"), 0)
	var params: Array = get_op.get("parameters", [])
	assert_gt(params.size(), 0)
	assert_eq(String((params[0] as Dictionary).get("in", "")), "path")
