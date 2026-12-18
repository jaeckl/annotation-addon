extends GutTest

var api: PaintRest
var registry: MappingRegistry
var dispatcher: Dispatcher
var ops: PaintRemoteOps


func before_each() -> void:
	ops = PaintOpsTestHelper.make_ops(64, 48)
	api = PaintRest.new()
	api.ops = ops
	registry = MappingRegistry.new()
	for row in MappingCompiler.new().compile(PaintRest, api):
		registry.add(row)
	dispatcher = Dispatcher.new(registry)


func _status(client: HttpTestClient) -> int:
	return client.exchange().response.status


func _json(client: HttpTestClient) -> Dictionary:
	var value: Variant = client.exchange().json()
	return value as Dictionary if value is Dictionary else {}


func test_rest_mirrors_info_color_layer_stamp() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.get_request("/api/paint/info")), 200)
	var info := _json(client)
	assert_eq(int(info.get("width", 0)), 64)
	assert_eq(_status(client.post("/api/paint/color").body({
		"which": "color1", "r": 0.0, "g": 1.0, "b": 0.0, "a": 1.0,
	})), 200)
	assert_true(bool(_json(client).get("ok", false)))
	assert_eq(_status(client.post("/api/paint/layers").body({"name": "Rest"})), 201)
	assert_true(bool(_json(client).get("ok", false)))
	assert_eq(_status(client.post("/api/paint/stamp").body({"x": 4, "y": 4})), 200)
	assert_true(bool(_json(client).get("ok", false)))


func test_rest_stroke_fill_shape_undo_redo() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.post("/api/paint/color").body({
		"which": "color1", "r": 1.0, "g": 0.0, "b": 0.0, "a": 1.0,
	})), 200)
	assert_eq(_status(client.post("/api/paint/stroke").body({
		"x0": 0, "y0": 0, "x1": 10, "y1": 0, "tool": "pencil",
	})), 200)
	assert_eq(_status(client.post("/api/paint/fill").body({"x": 20, "y": 20})), 200)
	assert_eq(_status(client.post("/api/paint/shapes").body({
		"kind": "rect", "x0": 2, "y0": 2, "x1": 12, "y1": 12, "commit": true,
	})), 200)
	assert_eq(_status(client.post("/api/paint/undo").body({})), 200)
	assert_true(bool(_json(client).get("ok", false)))
	assert_eq(_status(client.post("/api/paint/redo").body({})), 200)


func test_rest_canvas_png_json_and_raw() -> void:
	ops.colors.color1 = Color.BLUE
	ops.stamp_brush(5, 5)
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.get_request("/api/paint/canvas")), 200)
	var body := _json(client)
	assert_true(bool(body.get("ok", false)))
	assert_eq(String(body.get("mime", "")), "image/png")
	assert_gt(String(body.get("png_base64", "")).length(), 32)
	assert_eq(int(body.get("width", 0)), 64)
	assert_eq(_status(client.get_request("/api/paint/canvas.png").header("Accept", "image/png")), 200)
	var raw := client.exchange().response.body
	assert_gt(raw.size(), 8)
	assert_eq(raw[0], 0x89)
	assert_eq(raw[1], 0x50)
	assert_eq(raw[2], 0x4E)
	assert_eq(raw[3], 0x47)
	var ctype := String(client.exchange().response.headers.get("content-type", ""))
	assert_true(ctype.find("image/png") != -1)


func test_rest_layer_opacity_and_save() -> void:
	var client := HttpTestClient.new(dispatcher)
	var layer_id := ops.document.active_layer_id
	assert_eq(_status(client.post("/api/paint/layers/%s/opacity" % layer_id).body({"opacity": 0.5})), 200)
	assert_true(bool(_json(client).get("ok", false)))
	assert_eq(_status(client.post("/api/paint/save").body({"path": "user://paint_rest_test.png"})), 200)
	assert_true(bool(_json(client).get("ok", false)))


func test_compositor_export_png_shared_path() -> void:
	ops.document.active_layer().image.set_pixel(1, 1, Color.RED)
	ops.document.mark_dirty()
	var payload := ops.compositor.export_png()
	assert_true(bool(payload.get("ok", false)))
	var bytes := ops.compositor.export_png_bytes()
	assert_eq(bytes, Marshalls.base64_to_raw(String(payload.get("png_base64", ""))))


func test_rest_pixel_art_snap_zoom_palette_onion() -> void:
	var client := HttpTestClient.new(dispatcher)
	assert_eq(_status(client.post("/api/paint/snap").body({"enabled": true, "cell": 8})), 200)
	var snap := _json(client)
	assert_true(bool(snap.get("ok", false)))
	assert_eq(int(snap.get("snap_cell", 0)), 8)
	assert_eq(_status(client.post("/api/paint/zoom").body({"level": 4})), 200)
	assert_eq(int(_json(client).get("zoom_level", 0)), 4)
	assert_eq(_status(client.post("/api/paint/grid").body({"visible": true})), 200)
	assert_eq(_status(client.post("/api/paint/palette-lock").body({"on": true})), 200)
	assert_true(bool(_json(client).get("palette_lock", false)))
	assert_eq(_status(client.post("/api/paint/onion/from-layer").body({})), 200)
	assert_true(bool(_json(client).get("ok", false)))
	assert_eq(_status(client.post("/api/paint/onion").body({"visible": true, "opacity": 0.4})), 200)
	assert_eq(_status(client.get_request("/api/paint/info")), 200)
	var info := _json(client)
	assert_true(bool(info.get("snap_enabled", false)))
	assert_eq(int(info.get("zoom_level", 0)), 4)
	assert_true(bool(info.get("palette_lock", false)))
	assert_true(bool(info.get("onion_visible", false)))
	assert_eq(_status(client.post("/api/paint/onion/clear").body({})), 200)
