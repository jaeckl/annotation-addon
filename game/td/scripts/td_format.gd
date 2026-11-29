@Component
@Eager
class_name TdFormat
extends RefCounted

## Presentation formatter for TD copy. Not AOP — controllers inject this and
## write display strings onto view-models. Keys are stable i18n ids; English
## fallbacks apply until a Translation pack / future @Tr mark lands.

const KEY_GOLD := "td.hud.gold"
const KEY_LIVES := "td.hud.lives"
const KEY_WAVE := "td.hud.wave"
const KEY_STATUS := "td.hud.status"
const KEY_UPGRADE := "td.hud.upgrade"
const KEY_UPGRADE_MAX := "td.hud.upgrade_max"
const KEY_UPGRADE_IDLE := "td.hud.upgrade_idle"
const KEY_MENU_READY := "td.menu.save_ready"
const KEY_MENU_EMPTY := "td.menu.save_empty"
const KEY_MENU_NO_IOC := "td.menu.no_ioc"
const KEY_MENU_START_FAIL := "td.menu.start_fail"
const KEY_MENU_NO_SAVE := "td.menu.no_save"
const KEY_SAVE_OK := "td.save.ok"
const KEY_SAVE_FAIL := "td.save.fail"
const KEY_SAVE_RETRY := "td.save.retry"
const KEY_END_WIN := "td.overlay.win"
const KEY_END_LOST := "td.overlay.lost"

const _FALLBACK := {
	KEY_GOLD: "Gold: %d",
	KEY_LIVES: "Lives: %d",
	KEY_WAVE: "Wave: %d / %d",
	KEY_STATUS: "Build: %s (%d)  |  click tower twice or U to upgrade",
	KEY_UPGRADE: "Upgrade (%d)",
	KEY_UPGRADE_MAX: "MAX",
	KEY_UPGRADE_IDLE: "Upgrade",
	KEY_MENU_READY: "Save slot td1 ready",
	KEY_MENU_EMPTY: "No save yet — start a new game",
	KEY_MENU_NO_IOC: "IOCMainLoop missing — set application/run/main_loop_type to IOCMainLoop",
	KEY_MENU_START_FAIL: "Could not start run",
	KEY_MENU_NO_SAVE: "No save in slot td1",
	KEY_SAVE_OK: "Game saved",
	KEY_SAVE_FAIL: "Could not save — tap Retry",
	KEY_SAVE_RETRY: "Retry",
	KEY_END_WIN: "You win",
	KEY_END_LOST: "Defeat",
}


func fallbacks() -> Dictionary:
	return _FALLBACK.duplicate()


func gold(amount: int) -> String:
	return _fmt(KEY_GOLD, [amount])


func lives(amount: int) -> String:
	return _fmt(KEY_LIVES, [amount])


func wave(current: int, total: int) -> String:
	return _fmt(KEY_WAVE, [current, total])


func status(build_label: String, build_cost: int) -> String:
	return _fmt(KEY_STATUS, [build_label, build_cost])


func upgrade(cost: int) -> String:
	if cost < 0:
		return _fmt(KEY_UPGRADE_MAX, [])
	return _fmt(KEY_UPGRADE, [cost])


func upgrade_idle() -> String:
	return _fmt(KEY_UPGRADE_IDLE, [])


func menu_ready() -> String:
	return _fmt(KEY_MENU_READY, [])


func menu_empty() -> String:
	return _fmt(KEY_MENU_EMPTY, [])


func menu_no_ioc() -> String:
	return _fmt(KEY_MENU_NO_IOC, [])


func menu_start_fail() -> String:
	return _fmt(KEY_MENU_START_FAIL, [])


func menu_no_save() -> String:
	return _fmt(KEY_MENU_NO_SAVE, [])


func save_ok() -> String:
	return _fmt(KEY_SAVE_OK, [])


func save_fail() -> String:
	return _fmt(KEY_SAVE_FAIL, [])


func end_win() -> String:
	return _fmt(KEY_END_WIN, [])


func end_lost() -> String:
	return _fmt(KEY_END_LOST, [])


func _fmt(key: String, args: Array) -> String:
	return FormatRuntime.format(key, args, _FALLBACK)
