@Configuration
@ConfigurationPropertiesScan(root="res://addons/ioc_web")
class_name WebConfig
extends RefCounted

## Publishes the router, transport, and server. The listen node is registered
## only when server/enabled is true, so a default build does not open a port.


@Component
func mapping_registry() -> MappingRegistry:
	return MappingRegistry.new()


@Component
func web_json_codec() -> WebJsonCodec:
	return WebJsonCodec.new()


@Component
func request_id_filter() -> RequestIdFilter:
	return RequestIdFilter.new()


@ConditionalOnProperty(key="server/localhost_only", having_value="true")
@Component
func localhost_only_filter() -> LocalhostOnlyFilter:
	return LocalhostOnlyFilter.new()


@Component
func request_dispatcher(registry: MappingRegistry, properties: WebProperties, codec: WebJsonCodec, filters: Array[WebFilter], requests: Requests) -> Dispatcher:
	var dispatcher := Dispatcher.new(registry)
	dispatcher.error_detail = properties.error_detail
	dispatcher.cors_enabled = properties.cors_enabled
	dispatcher.codec = codec
	dispatcher.set_filters(filters)
	dispatcher.requests = requests
	return dispatcher


@ConditionalOnComponent(type_name="Mapper")
@Eager
@Component
func mapper_codec_wire(dispatcher: Dispatcher, mapper: Mapper) -> MapperCodecWire:
	var codec := MapperWebJsonCodec.new()
	codec.mapper = mapper
	dispatcher.codec = codec
	return MapperCodecWire.new()


@ConditionalOnClass(type_name="HttpServer")
@Component
func engine_http_transport(properties: WebProperties) -> HttpTransport:
	var transport := EngineHttpTransport.new()
	transport.keep_alive = properties.keep_alive
	transport.max_body_bytes = properties.max_body_bytes
	transport.max_header_bytes = properties.max_header_bytes
	transport.idle_timeout_ms = properties.idle_timeout_ms
	return transport


@ConditionalOnMissingComponent(type_name="HttpTransport")
@Component
func http_transport(properties: WebProperties) -> HttpTransport:
	var transport := TcpHttpTransport.new()
	transport.keep_alive = properties.keep_alive
	transport.max_body_bytes = properties.max_body_bytes
	transport.max_header_bytes = properties.max_header_bytes
	transport.idle_timeout_ms = properties.idle_timeout_ms
	transport.ssl_enabled = properties.ssl
	transport.ssl_key_path = properties.ssl_key
	transport.ssl_cert_path = properties.ssl_cert
	return transport


@Component
func open_api_generator() -> OpenApiGenerator:
	return OpenApiGenerator.new()


@ConditionalOnProperty(key="server/enabled", having_value="true")
@Eager
@Component
func web_server(transport: HttpTransport, dispatcher: Dispatcher, properties: WebProperties) -> WebServer:
	var server := WebServer.new()
	server.name = "WebServer"
	server.transport = transport
	server.dispatcher = dispatcher
	server.properties = properties
	return server
