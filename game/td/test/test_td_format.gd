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
	assert_true(formatted.from.equals(gold_ref), "from = TdHudModel::gold")
	assert_eq(formatted.key, "td.hud.gold")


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
