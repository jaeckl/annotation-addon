@Component
class_name SoVault
extends Node

## Authority-gated vault used by the ServerOnly tests.

var hits := 0
var last_label := ""


@ServerOnly
func apply_hit(amount: int) -> void:
	hits += amount


@ServerOnly
func label_hit(label: String) -> String:
	last_label = label
	hits += 1
	return label


@ServerOnly
func score() -> int:
	return hits


func plain_bump() -> void:
	hits += 10
