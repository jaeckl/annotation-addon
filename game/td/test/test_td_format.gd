extends GutTest

## TdFormat keys + English fallbacks.


func test_hud_member_ref_syntax() -> void:
	var gold_ref: MemberRef = TdHudModel::gold
	assert_eq(String(gold_ref.member_name), "gold")
	assert_eq(String(gold_ref.owner_type_name), "TdHudModel")
	assert_true(gold_ref.kind == MemberRef.KIND_PROPERTY, "gold is a property")
	assert_eq(gold_ref.as_string(), "TdHudModel::gold")
	var mark: Variant = AnnotationUtils.get_annotation_initialized(TdHudModel, Formatted, "gold_text")
	assert_not_null(mark, "gold_text is @Formatted")
	var formatted := mark as Formatted
	assert_true(formatted.from is MemberRef, "single from stays MemberRef")
	assert_true((formatted.from as MemberRef).equals(gold_ref), "from = TdHudModel::gold")
	assert_eq(formatted.sources().size(), 1)
	assert_true((formatted.sources()[0] as MemberRef).equals(gold_ref))
	assert_eq(formatted.key, "td.hud.gold")


func test_format_runtime_apply_on_hud_model() -> void:
	var model := TdHudModel.new()
	model.gold = 40
	model.wave_index = 2
	model.wave_count = 9
	var fallbacks := {
		"td.hud.gold": "Gold: %d",
		"td.hud.wave": "Wave: %d / %d",
	}
	var gold_mark: Variant = AnnotationUtils.get_annotation_initialized(TdHudModel, Formatted, "gold_text")
	assert_eq(FormatRuntime.apply(model, gold_mark as Formatted, fallbacks), "Gold: 40")
	var wave_mark: Variant = AnnotationUtils.get_annotation_initialized(TdHudModel, Formatted, "wave_text")
	assert_eq(FormatRuntime.apply(model, wave_mark as Formatted, fallbacks), "Wave: 2 / 9")


func test_hud_formatted_from_array() -> void:
	var wave_mark: Variant = AnnotationUtils.get_annotation_initialized(TdHudModel, Formatted, "wave_text")
	assert_not_null(wave_mark, "wave_text is @Formatted")
	var wave := wave_mark as Formatted
	assert_true(wave.from is Array, "multi from is Array")
	var wave_refs: Array = wave.sources()
	assert_eq(wave_refs.size(), 2)
	assert_eq((wave_refs[0] as MemberRef).as_string(), "TdHudModel::wave_index")
	assert_eq((wave_refs[1] as MemberRef).as_string(), "TdHudModel::wave_count")
	assert_eq(wave.key, "td.hud.wave")
	var status_mark: Variant = AnnotationUtils.get_annotation_initialized(TdHudModel, Formatted, "status_text")
	assert_not_null(status_mark, "status_text is @Formatted")
	var status := status_mark as Formatted
	var status_refs: Array = status.sources()
	assert_eq(status_refs.size(), 2)
	assert_eq((status_refs[0] as MemberRef).as_string(), "TdHudModel::build_label")
	assert_eq((status_refs[1] as MemberRef).as_string(), "TdHudModel::build_cost")


func test_format_uses_stable_keys_with_english_fallback() -> void:
	var format := TdFormat.new()
	assert_eq(format.gold(12), "Gold: 12")
	assert_eq(format.lives(3), "Lives: 3")
	assert_eq(format.wave(2, 9), "Wave: 2 / 9")
	assert_eq(format.status("Arrow", 40), "Build: Arrow (40)  |  click tower twice or U to upgrade")
	assert_eq(format.upgrade(30), "Upgrade (30)")
	assert_eq(format.upgrade(-1), "MAX")
	assert_eq(format.upgrade_idle(), "Upgrade")
	assert_eq(format.menu_ready(), "Save slot td1 ready")
	assert_eq(format.end_win(), "You win")
	assert_eq(format.end_lost(), "Defeat")
