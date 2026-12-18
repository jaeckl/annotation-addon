@Configuration
@ConfigurationPropertiesScan(root="res://addons/ioc_mcp")
class_name McpConfig
extends RefCounted

## Publishes the tool registry and MCP application.


@Component
func mcp_registry() -> McpRegistry:
	return McpRegistry.new()


@Component
func mcp_session(registry: McpRegistry, properties: McpProperties) -> McpSession:
	var session := McpSession.new(registry)
	session.properties = properties
	session.error_detail = properties.error_detail
	return session


@ConditionalOnProperty(key="mcp/enabled", having_value="true")
@Eager
@Component
func mcp_application(session: McpSession, properties: McpProperties) -> McpApplication:
	var app := McpApplication.new()
	app.name = "McpApplication"
	app.session = session
	app.properties = properties
	return app
