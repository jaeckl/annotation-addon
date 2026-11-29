extends GutTest

## TdFormat keys + English fallbacks.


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
