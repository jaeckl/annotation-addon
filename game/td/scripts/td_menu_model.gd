@Model
@SceneScoped
@Component
class_name TdMenuModel
extends RefCounted

## Menu presentation state. Controller refreshes from SaveSlots.

@Property
var status_text: String = "No save yet — start a new game"

@Property
var continue_disabled: bool = true
