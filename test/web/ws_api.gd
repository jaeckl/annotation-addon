@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController
class_name WsApi
extends RefCounted

var last_session: WebSocketSession


@WebSocketMapping(path="/ws/echo")
func echo(session: WebSocketSession) -> void:
	last_session = session
	session.send_text("hello")
