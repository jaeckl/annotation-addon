@Model
@SceneScoped
@Component
class_name TdOverlayModel
extends RefCounted

## Pause / end overlay presentation state.

@Property
var pause_visible: bool = false

@Property
var end_visible: bool = false

@Property
var end_title: String = "End"
