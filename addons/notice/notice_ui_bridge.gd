class_name NoticeUiBridge
extends RefCounted

## Maps UserNotice → Ui.present when the ui addon is present. NoticeHost still
## queues; this only drives chrome. Domain action Events are published by Ui.

@Inject var ui: Ui
@Inject var host: NoticeHost
@Inject var events: EventPublisher


@EventListener
func on_user_notice(notice: UserNotice) -> void:
	if ui == null or notice == null:
		return
	ui.present(_to_presentation(notice))


@EventListener
func on_ui_action(taken: UiActionTaken) -> void:
	## Sync host queue + emit NoticeActionTaken (domain Event already fired by Ui).
	if taken == null:
		return
	if host != null:
		if taken.replace_group != &"":
			host.clear_group(taken.replace_group)
		elif taken.presentation_id != &"":
			host.dismiss(taken.presentation_id)
	if events != null:
		var noted := NoticeActionTaken.new()
		noted.action_id = taken.action_id
		noted.notice_id = taken.presentation_id
		noted.replace_group = taken.replace_group
		events.publish(noted)


func _to_presentation(notice: UserNotice) -> UiPresentation:
	var p := UiPresentation.new()
	p.id = notice.id
	p.key = notice.key
	p.title_key = notice.title_key
	p.args = notice.args
	p.ttl_sec = notice.ttl_sec
	p.replace_group = notice.replace_group
	match notice.kind:
		UserNotice.Kind.BANNER:
			p.kind = UiPresentation.Kind.BANNER
		UserNotice.Kind.MODAL:
			p.kind = UiPresentation.Kind.MODAL
		_:
			p.kind = UiPresentation.Kind.TOAST
	var actions: Array = []
	for item in notice.actions:
		var src := item as NoticeAction
		if src == null:
			continue
		actions.append(UiAction.make(src.id, src.key, src.primary, src.event))
	p.actions = actions
	return p
