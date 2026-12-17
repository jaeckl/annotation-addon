class_name WebTest
extends GutTest

## Applies web test marks around each GUT method.
var web: WebTestRunner


func before_each() -> void:
	web = WebTestRunner.new()
	web.start(self, GutTestAdapter.new(self))
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Web:") == -1:
			err.handled = true


func after_each() -> void:
	if web != null:
		web.stop(self)
	web = null
	await get_tree().process_frame
	for child in get_tree().root.get_children():
		if child is WebServer:
			child.free()
