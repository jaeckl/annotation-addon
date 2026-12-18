extends GutTest


func test_read_json_fills_without_type_key() -> void:
	var mapper := Mapper.new()
	mapper.codec = JsonCodec.new()
	var instance := mapper.read_json(PlayerDto, '{"id":"p9","name":"Ada"}'.to_utf8_buffer()) as PlayerDto
	assert_not_null(instance)
	assert_eq(instance.id, "p9")
	assert_eq(instance.name, "Ada")


func test_write_json_omits_root_type() -> void:
	var mapper := Mapper.new()
	mapper.codec = JsonCodec.new()
	var dto := PlayerDto.new()
	dto.id = "p9"
	dto.name = "Ada"
	var text := mapper.write_json(dto).get_string_from_utf8()
	var parsed: Dictionary = JSON.parse_string(text)
	assert_false(parsed.has("_type"))
	assert_eq(String(parsed.get("name", "")), "Ada")
