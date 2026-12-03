@Model
@SceneScoped
@Component
class_name TdOverlayModel
extends RefCounted

## Structured overlay view-model. end_kind: 0 none, 1 win, 2 lost.

@Property
var pause_visible: bool = false

@Property
var end_visible: bool = false

@Property
var end_kind: int = 0

@Property
var end_title: String = "End"
