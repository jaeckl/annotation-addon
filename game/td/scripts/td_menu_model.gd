@Model
@SceneScoped
@Component
class_name TdMenuModel
extends RefCounted

## Structured menu view-model + formatter-produced status text.

@Property
var has_save: bool = false

@Property
var ioc_ready: bool = true

@Property
var continue_disabled: bool = true

@Property
var status_text: String = "No save yet — start a new game"
