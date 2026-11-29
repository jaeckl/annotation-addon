class_name NoticeHost
extends RefCounted

## Queues UserNotice events. replace_group keeps one live notice per concern.
## TTL expire for non-sticky entries. Chrome is optional (NoticeUiBridge → Ui).

@Inject var events: EventPublisher

var _notices: Array = []
var _ages: Dictionary = {}
var _next_id: int = 1


func list() -> Array:
	return _notices.duplicate()


func accept(notice: UserNotice) -> void:
	if notice == null:
		push_error("Notice: accept needs a UserNotice.")
		return
	if notice.id == &"":
		notice.id = StringName("notice_%d" % _next_id)
		_next_id += 1
	if notice.replace_group != &"":
		_remove_group(notice.replace_group, false)
	_notices.append(notice)
	_ages[notice.id] = 0.0
	_emit_changed()


func dismiss(notice_id: StringName) -> void:
	if _remove_id(notice_id):
		_emit_changed()


func clear_group(group: StringName) -> void:
	if group == &"":
		return
	if _remove_group(group, true):
		_emit_changed()


func clear() -> void:
	if _notices.is_empty():
		return
	_notices.clear()
	_ages.clear()
	_emit_changed()


func activate(notice_id: StringName, action_id: StringName) -> void:
	var notice := _find(notice_id)
	if notice == null:
		return
	var chosen: NoticeAction = null
	for item in notice.actions:
		var action := item as NoticeAction
		if action != null and action.id == action_id:
			chosen = action
			break
	if chosen != null and chosen.event != null and events != null:
		events.publish(chosen.event)
	if events != null:
		var taken := NoticeActionTaken.new()
		taken.action_id = action_id
		taken.notice_id = notice.id
		taken.replace_group = notice.replace_group
		events.publish(taken)
	_remove_id(notice.id)
	_emit_changed()


@EventListener
func on_user_notice(notice: UserNotice) -> void:
	accept(notice)


@Process
func tick(delta: float) -> void:
	if _notices.is_empty():
		return
	var expired: Array = []
	for notice in _notices:
		var n := notice as UserNotice
		if n == null or n.sticky or n.ttl_sec <= 0.0:
			continue
		var age := float(_ages.get(n.id, 0.0)) + delta
		_ages[n.id] = age
		if age >= n.ttl_sec:
			expired.append(n.id)
	if expired.is_empty():
		return
	for notice_id in expired:
		_remove_id(notice_id)
	_emit_changed()


func _find(notice_id: StringName) -> UserNotice:
	for item in _notices:
		var notice := item as UserNotice
		if notice != null and notice.id == notice_id:
			return notice
	return null


func _remove_id(notice_id: StringName) -> bool:
	var next: Array = []
	var removed := false
	for item in _notices:
		var notice := item as UserNotice
		if notice != null and notice.id == notice_id:
			removed = true
			_ages.erase(notice.id)
			continue
		next.append(item)
	_notices = next
	return removed


func _remove_group(group: StringName, report: bool) -> bool:
	var next: Array = []
	var removed := false
	for item in _notices:
		var notice := item as UserNotice
		if notice != null and notice.replace_group == group:
			removed = true
			_ages.erase(notice.id)
			continue
		next.append(item)
	_notices = next
	return removed if report else removed


func _emit_changed() -> void:
	if events == null:
		return
	var changed := NoticeChanged.new()
	changed.notices = list()
	events.publish(changed)
