class_name TdBattle
extends Node2D

## Thin battle shell. Scene-scoped modules own combat loop, overlays, input,
## HUD, and world binding. This root mostly keeps draw + redraw timing.

@Inject var settings: TdSettings
@Inject var loop: TdBattleLoop
@Inject var overlay: TdBattleOverlay
@Inject var pause_input: TdPauseInput


func _ready() -> void:
	# Draw + overlay refresh must keep running while MatchFlow pauses the tree.
	# Esc itself is handled by TdPauseInput.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if overlay != null:
		overlay.attach(self)
	queue_redraw()


func _process(delta: float) -> void:
	if loop != null:
		loop.advance(delta)
	if overlay != null:
		overlay.refresh()
	queue_redraw()


func _draw() -> void:
	if settings == null:
		return
	var size := settings.cell_size_f()
	for y in settings.grid_height:
		for x in settings.grid_width:
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(cell) * size, Vector2(size, size))
			var color := Color(0.18, 0.2, 0.24) if TdPath.is_path(cell) else Color(0.12, 0.14, 0.16)
			draw_rect(rect, color)
			draw_rect(rect, Color(0.05, 0.05, 0.05), false, 1.0)
