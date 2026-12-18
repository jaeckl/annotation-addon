@ConfigurationProperties(prefix="server")
class_name WebProperties
extends RefCounted

## server/* settings bound from the IoC property environment.
@export var enabled: bool = false
@export var address: String = "127.0.0.1"
@export var port: int = 8080
@export var max_body_bytes: int = 1048576
@export var max_header_bytes: int = 16384
@export var idle_timeout_ms: int = 10000
@export var error_detail: bool = false
@export var fail_on_mapping_error: bool = false
@export var cors_enabled: bool = false
@export var keep_alive: bool = false
@export var localhost_only: bool = false
@export var ssl: bool = false
@export var ssl_key: String = ""
@export var ssl_cert: String = ""
@export var openapi_enabled: bool = false
@export var openapi_title: String = "API"
@export var openapi_version: String = "1.0.0"

