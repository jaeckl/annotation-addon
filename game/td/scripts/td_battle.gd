class_name TdBattle
extends Node2D

## Thin battle shell. Combat loop, overlays, input, HUD, and world binding
## live in scene-scoped modules. This root keeps draw + redraw timing.

@Inject var settings: TdSettings
@Inject var loop: TdBattleLoop
@Inject var overlay: TdOverlayController
@Inject var pause_input: TdPauseInput


func _ready() -> void:
	# Draw keeps running while MatchFlow pauses the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	queue_redraw()


func _process(delta: float) -> void:
	if loop != null:
		loop.advance(delta)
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
