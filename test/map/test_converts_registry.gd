extends GutTest


func test_scalar_defaults() -> void:
	var registry := ConvertsRegistry.with_defaults()
	var as_int := registry.convert("42", TYPE_INT)
	assert_true(as_int["ok"])
	assert_eq(as_int["value"], 42)
	var as_float := registry.convert("1.5", TYPE_FLOAT)
	assert_true(as_float["ok"])
	assert_eq(as_float["value"], 1.5)
	var as_bool := registry.convert("true", TYPE_BOOL)
	assert_true(as_bool["ok"])
	assert_eq(as_bool["value"], true)


func test_bad_scalar_fails() -> void:
	var registry := ConvertsRegistry.with_defaults()
	var bad := registry.convert("nope", TYPE_INT)
	assert_false(bad["ok"])
	assert_engine_error("is not an int")


func test_string_to_date_default() -> void:
	var registry := ConvertsRegistry.with_defaults()
	var outcome := registry.convert("2026-12-18", TYPE_OBJECT, "DateValue")
	assert_true(outcome["ok"])
	var value := outcome["value"] as DateValue
	assert_not_null(value)
	assert_eq(value.to_iso_date(), "2026-12-18")


func test_string_to_list_csv_common_delimiters() -> void:
	var registry := ConvertsRegistry.with_defaults()
	var packed := registry.convert("a, b;c|d", TYPE_PACKED_STRING_ARRAY)
	assert_true(packed["ok"])
	assert_eq(PackedStringArray(packed["value"]), PackedStringArray(["a", "b", "c", "d"]))
	var array_out := registry.convert("x,,y", TYPE_ARRAY)
	assert_true(array_out["ok"])
	assert_eq(array_out["value"], ["x", "y"])
	var spaces := registry.convert("New York,Boston", TYPE_ARRAY)
	assert_true(spaces["ok"])
	assert_eq(spaces["value"], ["New York", "Boston"])


func test_user_converter_wins_by_order() -> void:
	var registry := ConvertsRegistry.with_defaults()
	registry.register({
		"id": "double_int",
		"order": 0,
		"source_type": TYPE_STRING,
		"target_type": TYPE_INT,
		"target_class": "",
		"callable": func(value: Variant) -> int: return String(value).to_int() * 2,
		"label": "double_int",
	})
	var outcome := registry.convert("21", TYPE_INT)
	assert_true(outcome["ok"])
	assert_eq(outcome["value"], 42)


func test_pinned_id_selects_converter() -> void:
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
	var pinned := registry.convert("12/18/2026", TYPE_OBJECT, "DateValue", "slash_date")
	assert_true(pinned["ok"])
	assert_eq((pinned["value"] as DateValue).to_iso_date(), "2026-12-18")
	var defaulted := registry.convert("2026-12-18", TYPE_OBJECT, "DateValue")
	assert_true(defaulted["ok"])
	assert_eq((defaulted["value"] as DateValue).day, 18)
