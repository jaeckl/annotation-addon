@Configuration
class_name WebConfig
extends RefCounted

## Publishes the router, transport, and server. The listen node is registered
## only when server/enabled is true, so a default build does not open a port.


@Component
func web_properties() -> WebProperties:
	var properties := WebProperties.new()
	properties.load_defaults()
	return properties


@Component
func mapping_registry() -> MappingRegistry:
	return MappingRegistry.new()


@Component
func request_dispatcher(registry: MappingRegistry, properties: WebProperties) -> Dispatcher:
	var dispatcher := Dispatcher.new(registry)
	dispatcher.error_detail = properties.error_detail
	return dispatcher


@ConditionalOnMissingComponent(type_name="HttpTransport")
@Component
func http_transport() -> HttpTransport:
	return TcpHttpTransport.new()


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
