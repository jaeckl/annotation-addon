extends GutTest


func test_multipart_upload_binds_parts() -> void:
	var api := MultipartApi.new()
	var registry := MappingRegistry.new()
	for row in MappingCompiler.new().compile(MultipartApi, api):
		registry.add(row)
	var dispatcher := Dispatcher.new(registry)
	var boundary := "----bound"
	var body := PackedByteArray()
	body.append_array(("--%s\r\n" % boundary).to_utf8_buffer())
	body.append_array("Content-Disposition: form-data; name=\"name\"\r\n\r\nAda\r\n".to_utf8_buffer())
	body.append_array(("--%s\r\n" % boundary).to_utf8_buffer())
	body.append_array("Content-Disposition: form-data; name=\"file\"; filename=\"a.txt\"\r\nContent-Type: text/plain\r\n\r\nhi\r\n".to_utf8_buffer())
	body.append_array(("--%s--\r\n" % boundary).to_utf8_buffer())
	var request := WebRequest.new()
	request.method = "POST"
	request.path = "/upload"
	request.content_type = "multipart/form-data; boundary=%s" % boundary
	request.body = body
	var response := dispatcher.handle(request)
	assert_eq(response.status, 200)
	var parsed: Variant = JSON.parse_string(response.body_text())
	assert_true(parsed is Dictionary)
	assert_eq(String((parsed as Dictionary).get("name", "")), "Ada")
	assert_eq(String((parsed as Dictionary).get("filename", "")), "a.txt")
	assert_eq(int((parsed as Dictionary).get("size", 0)), 2)
