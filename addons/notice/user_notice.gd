class_name UserNotice
extends Event

## Player-facing notice contract. Domain bridges publish this; NoticeHost
## queues it; NoticeUiBridge maps to Ui chrome when present.

enum Severity { INFO, WARN, ERROR, CRITICAL }
enum Kind { TOAST, BANNER, MODAL }

var id: StringName = &""
var severity: Severity = Severity.ERROR
var kind: Kind = Kind.TOAST
var key: String = ""
var title_key: String = ""
var args: Array = []
var detail: String = ""
var source: StringName = &""
var sticky: bool = false
var ttl_sec: float = 4.0
var actions: Array = []
var replace_group: StringName = &""


static func toast(message_key: String, message_args: Array = [], ttl: float = 4.0) -> UserNotice:
	var n := UserNotice.new()
	n.severity = Severity.INFO
	n.kind = Kind.TOAST
	n.key = message_key
	n.args = message_args
	n.ttl_sec = ttl
	return n


static func banner(message_key: String, message_args: Array = [], sev: Severity = Severity.WARN) -> UserNotice:
	var n := UserNotice.new()
	n.severity = sev
	n.kind = Kind.BANNER
	n.key = message_key
	n.args = message_args
	n.ttl_sec = 0.0
	return n


static func modal(body_key: String, modal_actions: Array, body_args: Array = [], title: String = "", sev: Severity = Severity.ERROR) -> UserNotice:
	var n := UserNotice.new()
	n.severity = sev
	n.kind = Kind.MODAL
	n.key = body_key
	n.title_key = title
	n.args = body_args
	n.actions = modal_actions
	n.sticky = true
	n.ttl_sec = 0.0
	return n
