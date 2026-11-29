class_name UiAction
extends RefCounted

## One button (or toast action) on a presentation. id is what awaiters get;
## key is the FormatRuntime / Translation label. Optional event is published
## on press when Ui has an EventPublisher.

var id: StringName = &"dismiss"
var key: String = ""
var primary: bool = false
var event: Event = null


static func make(action_id: StringName, label_key: String, is_primary: bool = false, publish: Event = null) -> UiAction:
	var action := UiAction.new()
	action.id = action_id
	action.key = label_key
	action.primary = is_primary
	action.event = publish
	return action
