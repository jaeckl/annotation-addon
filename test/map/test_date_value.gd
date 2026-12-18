extends GutTest


func test_from_iso_date_only() -> void:
	var value := DateValue.from_iso("2026-12-18")
	assert_not_null(value)
	assert_eq(value.year, 2026)
	assert_eq(value.month, 12)
	assert_eq(value.day, 18)
	assert_eq(value.to_iso_date(), "2026-12-18")


func test_from_iso_datetime_and_z() -> void:
	var value := DateValue.from_iso("2026-12-18T14:30:05Z")
	assert_not_null(value)
	assert_eq(value.hour, 14)
	assert_eq(value.minute, 30)
	assert_eq(value.second, 5)


func test_from_iso_rejects_garbage() -> void:
	assert_null(DateValue.from_iso("18.12.2026"))
	assert_null(DateValue.from_iso(""))


func test_from_slash() -> void:
	var value := DateValue.from_slash("12/18/2026")
	assert_not_null(value)
	assert_eq(value.month, 12)
	assert_eq(value.day, 18)
	assert_eq(value.year, 2026)
