extends GutTest


func test_html_produces_text_html() -> void:
	var api := HtmlApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(HtmlApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var request := WebRequest.new()
	request.method = "GET"
	request.path = "/page"
	request.headers["accept"] = "text/html"
	var response := dispatcher.handle(request)
	assert_eq(response.status, 200)
	assert_eq(response.get_header("content-type"), "text/html; charset=utf-8")
	assert_true(response.body_text().find("<html>") != -1)


func test_html_reject_json_accept() -> void:
	var api := HtmlApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(HtmlApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var request := WebRequest.new()
	request.method = "GET"
	request.path = "/page"
	request.headers["accept"] = "application/json"
	var response := dispatcher.handle(request)
	assert_eq(response.status, 406)
