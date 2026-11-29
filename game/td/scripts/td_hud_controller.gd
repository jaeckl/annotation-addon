@Controller
@SceneScoped
@Component
class_name TdHudController
extends RefCounted

## Binds TdHudModel to TdHudView. Fills structured fields, then TdFormat
## produces the bound display strings.

@Inject var view: TdHudView
@Inject var model: TdHudModel
@Inject var format: TdFormat
@Inject var wallet: TdWallet
@Inject var waves: TdWaveDirector
@Inject var towers: TdTowerField
@Inject var catalog: TdCatalog
@Inject var screens: ScreenHost

@Bind var gold_label: Label
@Bind var lives_label: Label
@Bind var wave_label: Label
@Bind var status_label: Label
@Bind var upgrade_button: Button
@Bind var arrow_button: Button
@Bind var cannon_button: Button
@Bind var slow_button: Button


@Ready
func arm() -> void:
	_sync()
	Bindings.link(Bindings.text(gold_label), model.gold_text)
	Bindings.link(Bindings.text(lives_label), model.lives_text)
	Bindings.link(Bindings.text(wave_label), model.wave_text)
	Bindings.link(Bindings.text(status_label), model.status_text)
	Bindings.link(Bindings.property(upgrade_button, ^":text"), model.upgrade_text)
	Bindings.link(Bindings.property(upgrade_button, ^":disabled"), model.upgrade_disabled)
	Bindings.on(arrow_button.pressed).to(_pick_arrow)
	Bindings.on(cannon_button.pressed).to(_pick_cannon)
	Bindings.on(slow_button.pressed).to(_pick_slow)
	Bindings.on(upgrade_button.pressed).to(_upgrade)
	screens.show(view)


@Process
func tick(_delta: float) -> void:
	_sync()


func _sync() -> void:
	if model == null or format == null:
		return
	if wallet != null:
		model.gold = wallet.gold
		model.lives = wallet.lives
	if waves != null:
		model.wave_index = waves.current_display()
		model.wave_count = waves.wave_count()
	if towers != null and catalog != null:
		var spec := catalog.tower(towers.build_kind)
		model.build_label = str(spec.get("label", towers.build_kind))
		model.build_cost = int(spec.get("build_cost", 0))
		model.has_selection = towers.selected != null
		model.upgrade_cost = towers.selected.upgrade_cost() if towers.selected != null else -1
		model.upgrade_disabled = (not model.has_selection) or model.upgrade_cost < 0
	_present()


func _present() -> void:
	model.gold_text = format.gold(model.gold)
	model.lives_text = format.lives(model.lives)
	model.wave_text = format.wave(model.wave_index, model.wave_count)
	model.status_text = format.status(model.build_label, model.build_cost)
	if model.has_selection:
		model.upgrade_text = format.upgrade(model.upgrade_cost)
	else:
		model.upgrade_text = format.upgrade_idle()


func _pick_arrow() -> void:
	if towers != null:
		towers.select_build(&"arrow")


func _pick_cannon() -> void:
	if towers != null:
		towers.select_build(&"cannon")


func _pick_slow() -> void:
	if towers != null:
		towers.select_build(&"slow")


func _upgrade() -> void:
	if towers != null:
		towers.upgrade_selected()
