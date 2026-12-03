@Model
@RunScope
@Eager
@Component
class_name TdHudModel
extends RefCounted

## Structured HUD view-model. Controllers fill raw fields; @Formatted display
## strings are woven by PropertyWeaver (FormatRuntime).

@Property
var gold: int = 0

@Property
var lives: int = 0

@Property
var wave_index: int = 1

@Property
var wave_count: int = 1

@Property
var build_label: String = "Arrow"

@Property
var build_cost: int = 0

@Property
var upgrade_cost: int = -1

@Property
var has_selection: bool = false

@Property
var upgrade_disabled: bool = true

## Bound display strings. `from` = one MemberRef or Array (placeholder order).
@Property
@Formatted(from = TdHudModel::gold, key = "td.hud.gold", template = "Gold: %d")
var gold_text: String = "Gold: 0"

@Property
@Formatted(from = TdHudModel::lives, key = "td.hud.lives", template = "Lives: %d")
var lives_text: String = "Lives: 0"

@Property
@Formatted(from = [TdHudModel::wave_index, TdHudModel::wave_count], key = "td.hud.wave", template = "Wave: %d / %d")
var wave_text: String = "Wave: 1 / 1"

@Property
@Formatted(from = [TdHudModel::build_label, TdHudModel::build_cost], key = "td.hud.status", template = "Build: %s (%d)  |  click tower twice or U to upgrade")
var status_text: String = "Build"

@Property
var upgrade_text: String = "Upgrade"
