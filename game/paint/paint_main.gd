extends Control

## Thin paint shell. Injects scene MVC products so IoC builds them (TD pattern).

@Inject var tools: PaintToolStripController
@Inject var colors: PaintColorController
@Inject var layers: PaintLayersController
@Inject var status: PaintStatusController
@Inject var canvas_input: PaintCanvasInput
