@ConfigurationProperties(prefix="paint")
class_name PaintSettings
extends RefCounted

## Tunables for the Paint dogfood app. Bound from game/paint/config/paint.cfg.

@export
@Min(16)
@Max(4096)
var canvas_width: int = 800

@export
@Min(16)
@Max(4096)
var canvas_height: int = 600

@export
@Min(1)
@Max(256)
var max_undo: int = 32

@export
@Min(1)
@Max(64)
var default_brush_size: int = 3

@export
var checkerboard: bool = true


func size() -> Vector2i:
	return Vector2i(canvas_width, canvas_height)
