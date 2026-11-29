class_name UiActionTaken
extends Event

## Published when a player picks an action on a Ui widget. Domain listeners
## can react without depending on the Control tree.

var action_id: StringName = &""
var presentation_id: StringName = &""
var replace_group: StringName = &""
