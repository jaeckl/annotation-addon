class_name TweenPlainFlash
extends Node2D

## Plain Node with @TweenPlay and no IoC product marks.

var body_ran := 0


@TweenPlay(props = { "modulate:a": 0.0 }, duration = 0.05)
func flash() -> void:
	body_ran += 1
