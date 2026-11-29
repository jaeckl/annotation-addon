@Model
@RunScope
@Eager
@Component
class_name TdHudModel
extends RefCounted

## Structured HUD view-model. Controllers fill raw fields, then TdFormat
## writes the bound display strings.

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
@Formatted(from = TdHudModel::gold, key = "td.hud.gold")
var gold_text: String = "Gold: 0"

@Property
@Formatted(from = TdHudModel::lives, key = "td.hud.lives")
var lives_text: String = "Lives: 0"

@Property
@Formatted(from = [TdHudModel::wave_index, TdHudModel::wave_count], key = "td.hud.wave")
var wave_text: String = "Wave: 1"

@Property
@Formatted(from = [TdHudModel::build_label, TdHudModel::build_cost], key = "td.hud.status")
var status_text: String = "Build"

@Property
var upgrade_text: String = "Upgrade"
