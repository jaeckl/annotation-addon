extends GutTest


func test_map_hook_registers_converts_from_configuration() -> void:
	var box := IOCContainer.new()
	box.setup(get_tree())
	box.discover_only([MapConfig, MapHook, MapAppConverters], true)
	for err in get_errors():
		err.handled = true
	var registry := box.resolve(ConvertsRegistry) as ConvertsRegistry
	assert_not_null(registry)
	var mapper := box.resolve(FieldMapper) as FieldMapper
	assert_not_null(mapper)
	var outcome := registry.convert("12/18/2026", TYPE_OBJECT, "DateValue", "slash_date")
	assert_true(outcome["ok"], "registered slash_date converter")
	assert_eq((outcome["value"] as DateValue).to_iso_date(), "2026-12-18")
	var dto := MapPinnedDto.new()
	assert_true(mapper.fill(dto, {"starts_at": "03/04/2025"}))
	assert_eq(dto.starts_at.to_iso_date(), "2025-03-04")
	box.shutdown()
	await get_tree().process_frame
