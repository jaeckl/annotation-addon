extends GutTest


func test_a_node_handler_is_rejected() -> void:
	var node: NodeApi = autofree(NodeApi.new())
	var rows := MappingCompiler.new().compile(NodeApi, node)
	assert_eq(rows.size(), 0)
	assert_push_error("Web: NodeApi is a Node")


func test_a_static_handler_is_rejected() -> void:
	var rows := MappingCompiler.new().compile(StaticApi, StaticApi.new())
	assert_eq(rows.size(), 0)
	assert_push_error("Web: StaticApi.ping is static")


func test_an_unmarked_parameter_is_rejected() -> void:
	var rows := MappingCompiler.new().compile(UnmarkedParamApi, UnmarkedParamApi.new())
	assert_eq(rows.size(), 0)
	assert_push_error("Web: UnmarkedParamApi.ping parameter id has no bind mark")


func test_a_path_without_a_slash_and_a_missing_path_variable_are_rejected() -> void:
	var rows := MappingCompiler.new().compile(BadPathApi, BadPathApi.new())
	assert_eq(rows.size(), 0)
	assert_push_error("Web: BadPathApi path must start with /")
	assert_push_error("Web: BadPathApi.one path {id} has no @PathVariable")


func test_an_await_handler_is_rejected() -> void:
	var rows := MappingCompiler.new().compile(AwaitApi, AwaitApi.new())
	assert_eq(rows.size(), 0)
	assert_push_error("Web: AwaitApi.ping cannot await")


func test_echo_routes_compile() -> void:
	var rows := MappingCompiler.new().compile(EchoApi, EchoApi.new())
	assert_gt(rows.size(), 0)
