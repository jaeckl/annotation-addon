@Component
class_name SxRules
extends RefCounted

@Inject var wallet: SxWallet
@Inject var log: SxLog


@SpawnGuard("build.no_cash")
func can_afford(spec: SxBuildingSpec, _lot: SxLot) -> bool:
	return wallet.gold >= spec.cost


@SpawnHandler
func settle(building: SxBuilding, lot: SxLot, spec: SxBuildingSpec) -> void:
	wallet.gold -= spec.cost
	log.add("settle:%s:%s" % [building.is_inside_tree(), lot.name])