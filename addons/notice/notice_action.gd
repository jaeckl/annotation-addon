class_name NoticeAction
extends RefCounted

## Button / toast action on a UserNotice. id is what awaiters / logs see;
## key is FormatRuntime label. event is published on press (bus-native).

var id: StringName = &"dismiss"
var key: String = ""
var primary: bool = false
var event: Event = null


static func make(action_id: StringName, label_key: String, is_primary: bool = false, publish: Event = null) -> NoticeAction:
	var action := NoticeAction.new()
	action.id = action_id
	action.key = label_key
	action.primary = is_primary
	action.event = publish
	return action
