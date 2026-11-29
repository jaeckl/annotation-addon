class_name UiPresentation
extends RefCounted

## What to show through Ui. Notice bridges map domain payloads into this;
## controllers may build one for local confirms.

enum Kind { TOAST, BANNER, MODAL }

var id: StringName = &""
var kind: Kind = Kind.TOAST
var key: String = ""
var title_key: String = ""
var args: Array = []
var ttl_sec: float = 4.0
var replace_group: StringName = &""
var actions: Array = []


static func toast(message_key: String, message_args: Array = [], ttl: float = 4.0) -> UiPresentation:
	var p := UiPresentation.new()
	p.kind = Kind.TOAST
	p.key = message_key
	p.args = message_args
	p.ttl_sec = ttl
	return p


static func banner(message_key: String, message_args: Array = []) -> UiPresentation:
	var p := UiPresentation.new()
	p.kind = Kind.BANNER
	p.key = message_key
	p.args = message_args
	p.ttl_sec = 0.0
	return p


static func modal(body_key: String, modal_actions: Array, body_args: Array = [], title: String = "") -> UiPresentation:
	var p := UiPresentation.new()
	p.kind = Kind.MODAL
	p.key = body_key
	p.title_key = title
	p.args = body_args
	p.actions = modal_actions
	p.ttl_sec = 0.0
	return p
