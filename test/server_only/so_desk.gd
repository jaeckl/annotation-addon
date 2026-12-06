@Component
class_name SoDesk
extends RefCounted

## Wrong shape on purpose: @ServerOnly on a RefCounted.


@ServerOnly
func secret() -> String:
	return "leak"
