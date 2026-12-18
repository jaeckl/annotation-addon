@Configuration
class_name MapAppConverters
extends RefCounted

## Test host that registers a slash-date converter.


@Converts(id="slash_date", order=10)
func parse_slash(text: String) -> DateValue:
	return DateValue.from_slash(text)
