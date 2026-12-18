@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController
class_name HtmlApi
extends RefCounted


@GetMapping(path="/page", produces="text/html")
func page() -> String:
	return "<html><body>ok</body></html>"
