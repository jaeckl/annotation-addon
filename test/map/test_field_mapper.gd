extends GutTest


func test_fill_scalars_date_and_list() -> void:
	var mapper := FieldMapper.new()
	var dto := MapDto.new()
	assert_true(mapper.fill(dto, {
		"title": "Launch",
		"seats": "10",
		"active": "true",
		"starts_at": "2026-12-18",
		"tags": "red, green|blue",
		"labels": "a;b",
	}))
	assert_eq(dto.title, "Launch")
	assert_eq(dto.seats, 10)
	assert_eq(dto.active, true)
	assert_not_null(dto.starts_at)
	assert_eq(dto.starts_at.to_iso_date(), "2026-12-18")
	assert_eq(dto.tags, PackedStringArray(["red", "green", "blue"]))
	assert_eq(dto.labels, ["a", "b"])


func test_fill_ignores_unknown_keys_and_keeps_defaults() -> void:
	var mapper := FieldMapper.new()
	var dto := MapDto.new()
	dto.seats = 3
	assert_true(mapper.fill(dto, {"title": "Hi", "extra": "nope"}))
	assert_eq(dto.title, "Hi")
	assert_eq(dto.seats, 3)


func test_fill_nested_object() -> void:
	var mapper := FieldMapper.new()
	var dto := MapDto.new()
	assert_true(mapper.fill(dto, {
		"title": "Nest",
		"nested": {"name": "child", "count": "4"},
	}))
	assert_not_null(dto.nested)
	assert_eq(dto.nested.name, "child")
	assert_eq(dto.nested.count, 4)


func test_create_builds_instance() -> void:
	var mapper := FieldMapper.new()
	var dto := mapper.create(MapDto, {"title": "Made", "seats": "2"}) as MapDto
	assert_not_null(dto)
	assert_eq(dto.title, "Made")
	assert_eq(dto.seats, 2)


func test_fill_all_or_nothing_on_bad_convert() -> void:
	var mapper := FieldMapper.new()
	var dto := MapDto.new()
	dto.title = "keep"
	dto.seats = 9
	assert_false(mapper.fill(dto, {"title": "new", "seats": "nope"}))
	assert_engine_error("is not an int")
	assert_eq(dto.title, "keep")
	assert_eq(dto.seats, 9)


func test_composed_and_direct_use_converter_pin() -> void:
	var registry := ConvertsRegistry.with_defaults()
	registry.register({
		"id": "slash_date",
		"order": 10,
		"source_type": TYPE_STRING,
		"target_type": TYPE_OBJECT,
		"target_class": "DateValue",
		"callable": func(value: Variant) -> DateValue: return DateValue.from_slash(String(value)),
		"label": "slash_date",
	})
	var mapper := FieldMapper.new(registry)
	var dto := MapPinnedDto.new()
	assert_true(mapper.fill(dto, {
		"starts_at": "12/18/2026",
		"also": "01/02/2027",
	}))
	assert_eq(dto.starts_at.to_iso_date(), "2026-12-18")
	assert_eq(dto.also.to_iso_date(), "2027-01-02")


func test_convert_member_uses_field_type() -> void:
	var mapper := FieldMapper.new()
	var outcome := mapper.convert_member(MapDto, &"seats", "8")
	assert_true(outcome["ok"])
	assert_eq(outcome["value"], 8)
