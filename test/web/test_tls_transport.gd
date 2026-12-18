extends GutTest


func test_ssl_defaults_off_and_loopback_can_self_sign() -> void:
	var transport := TcpHttpTransport.new()
	assert_false(transport.ssl_enabled)
	transport.ssl_enabled = true
	assert_eq(transport.listen("127.0.0.1", 0), OK)
	assert_gt(transport.local_port(), 0)
	assert_not_null(transport.ssl_options)
	transport.close()


func test_ssl_non_loopback_without_certs_fails() -> void:
	var transport := TcpHttpTransport.new()
	transport.ssl_enabled = true
	assert_eq(transport.listen("0.0.0.0", 0), ERR_INVALID_PARAMETER)
	assert_push_error("Web: server/ssl needs key and certificate")
