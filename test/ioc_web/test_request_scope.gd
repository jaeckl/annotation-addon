extends GutTest

var box: IOCContainer


func before_each() -> void:
	ProjectSettings.set_setting("web/test_fixtures", "true")
	ProjectSettings.set_setting("server/enabled", false)
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1 and text.find("IOC:") == -1:
			err.handled = true


func after_each() -> void:
	if box != null:
		box.shutdown()
	box = null
	ProjectSettings.set_setting("web/test_fixtures", null)
	ProjectSettings.set_setting("server/enabled", null)
	await get_tree().process_frame


func test_requests_resolve_request_scoped_with_principal() -> void:
	var requests := box.resolve(Requests) as Requests
	assert_not_null(requests)
	var exchange := WebExchange.new()
	exchange.set_attribute("principal", WebPrincipal.new("Cy", []))
	assert_true(requests.open(exchange))
	var greeter := requests.resolve(RequestScopedGreeter) as RequestScopedGreeter
	assert_not_null(greeter)
	assert_eq(greeter.greet(), "hi Cy")
	assert_eq(requests.principal().name, "Cy")
	requests.close()
	assert_false(requests.is_open())


func test_dispatcher_opens_request_scope() -> void:
	var dispatcher := box.resolve(Dispatcher) as Dispatcher
	assert_not_null(dispatcher.requests)
	var exchange := WebExchange.new()
	exchange.request.method = "GET"
	exchange.request.path = "/whoami"
	exchange.set_attribute("principal", WebPrincipal.new("Dee", []))
	dispatcher.dispatch(exchange)
	assert_eq(exchange.response.status, 200)
	var parsed: Variant = JSON.parse_string(exchange.response.body_text())
	assert_eq(String((parsed as Dictionary).get("name", "")), "Dee")
	assert_false(RequestScopeContext.is_open())
