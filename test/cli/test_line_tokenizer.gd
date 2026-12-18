extends GutTest


func test_empty_and_whitespace() -> void:
	assert_eq(LineTokenizer.tokenize("").size(), 0)
	assert_eq(LineTokenizer.tokenize("   \t  ").size(), 0)
	var parsed := LineTokenizer.parse("")
	assert_true(parsed["ok"])


func test_simple_split() -> void:
	var tokens := LineTokenizer.tokenize("save write demo")
	assert_eq(tokens.size(), 3)
	assert_eq(tokens[0], "save")
	assert_eq(tokens[1], "write")
	assert_eq(tokens[2], "demo")


func test_double_quotes_keep_spaces() -> void:
	var tokens := LineTokenizer.tokenize('greet hello "Ada Lovelace"')
	assert_eq(tokens.size(), 3)
	assert_eq(tokens[2], "Ada Lovelace")


func test_single_quotes_keep_spaces() -> void:
	var tokens := LineTokenizer.tokenize("greet hello 'Ada Lovelace'")
	assert_eq(tokens.size(), 3)
	assert_eq(tokens[2], "Ada Lovelace")


func test_escaped_space_outside_quotes() -> void:
	var tokens := LineTokenizer.tokenize("save write slot\\ with\\ space")
	assert_eq(tokens.size(), 3)
	assert_eq(tokens[2], "slot with space")


func test_escaped_quote_inside_double() -> void:
	var tokens := LineTokenizer.tokenize('say "say \\"hi\\""')
	assert_eq(tokens.size(), 2)
	assert_eq(tokens[1], 'say "hi"')


func test_flag_and_value() -> void:
	var tokens := LineTokenizer.tokenize("save write demo --force")
	assert_eq(tokens.size(), 4)
	assert_eq(tokens[3], "--force")


func test_unclosed_quote_fails() -> void:
	var parsed := LineTokenizer.parse('save write "demo')
	assert_false(parsed["ok"])
	assert_true(String(parsed["message"]).find("unclosed quote") != -1)


func test_trailing_backslash_fails() -> void:
	var parsed := LineTokenizer.parse("save write\\")
	assert_false(parsed["ok"])
	assert_true(String(parsed["message"]).find("trailing backslash") != -1)
