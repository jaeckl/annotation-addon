# Paint (MS Paint clone dogfood)

PackedScene showcase for annotation-addon **IoC + MVC + MCP + REST**.

Design / decisions (Library SoT): Project Library `docs/ms-paint-clone-design.md` (P1–P12 locked).

## Run

Use annotation-fork Godot (`jaeckl/godot` `custom`) with this addon project:

```bash
godot --path . res://game/paint/paint_main.tscn
```

CI keeps `run/main_scene` on `samples/ioc/demo.tscn`. Point the main scene at `game/paint/paint_main.tscn` locally when dogfooding.

## MCP

Paint tools live on `@McpServer` class `PaintMcp` (not on MVC / REST). Enable stdio MCP with `mcp/enabled=true` (default **false**). In-process tests use `McpTestClient` under `game/paint/test/`.

## REST

HTTP mirror lives on `@RestController` class `PaintRest` at `/api/paint` (not mixed with `@McpServer` / MVC). Listening is gated by **`server/enabled=true`** (`addons/ioc_web`; default **false**) — same surprise profile as other web controllers. Both bridges call `PaintRemoteOps` → domain services.

### MCP ↔ REST map

| MCP tool | REST | Notes |
| --- | --- | --- |
| `paint_info` | `GET /api/paint/info` | Canvas size, layers, tool, colors |
| `set_color` | `POST /api/paint/color` | JSON `{ which, r, g, b, a }` |
| `new_layer` | `POST /api/paint/layers` | JSON `{ name }` → 201 |
| `set_layer_opacity` | `POST /api/paint/layers/{id}/opacity` | JSON `{ opacity }` |
| `stamp_brush` | `POST /api/paint/stamp` | JSON `{ x, y, brush_id?, use_color2? }` |
| `stroke_line` | `POST /api/paint/stroke` | JSON `{ x0, y0, x1, y1, tool? }` |
| `flood_fill` | `POST /api/paint/fill` | JSON `{ x, y, use_color2? }` |
| `add_shape` | `POST /api/paint/shapes` | JSON `{ kind, x0, y0, x1, y1, commit? }` |
| `undo` | `POST /api/paint/undo` | |
| `redo` | `POST /api/paint/redo` | |
| `load_brush_png` | `POST /api/paint/brushes/load` | JSON `{ path }` |
| `save_png` | `POST /api/paint/save` | JSON `{ path }` — write flattened file |
| `canvas_png` | `GET /api/paint/canvas` | **Merged** visible layers → one PNG |
| (same pixels) | `GET /api/paint/canvas.png` | Raw `image/png` bytes of that merge |
| `set_grid` | `POST /api/paint/grid` | Pixel grid overlay `{ visible }` |
| `set_snap` | `POST /api/paint/snap` | Stroke snap `{ enabled, cell? }` (1/2/4/8) |
| `set_zoom` | `POST /api/paint/zoom` | NN integer zoom `{ level }` (1/2/4/8) |
| `set_onion` | `POST /api/paint/onion` | Onion visibility/opacity |
| `load_onion_png` | `POST /api/paint/onion/load` | PNG path as reference underlay |
| `onion_from_layer` | `POST /api/paint/onion/from-layer` | Use layer pixels as onion |
| `clear_onion` | `POST /api/paint/onion/clear` | Clear reference |
| `set_palette_lock` | `POST /api/paint/palette-lock` | Indexed Color1/2 + fill |

**Pixel-art chrome:** tool-strip toggles/chips for Grid, Snap (1/2/4/8), Zoom 1×/2×/4×/8× (nearest-neighbor), Onion, Indexed palette lock. Strokes snap when Snap is on; `PaintRemoteOps` applies the same snap to stamp/stroke/fill/shape.

**Vision-ready MCP:** `canvas_png` is not text-only. `McpSession` turns image-export dicts (`mime`/`mimeType` + `png_base64`/`data`) into MCP content blocks:

1. `{ "type": "image", "mimeType": "image/png", "data": "<base64>" }` — Cursor/LLM harness can display
2. `{ "type": "text", "text": "<slim JSON meta without base64>" }` — width/height/ok

REST `GET /canvas` stays JSON `{ ok, width, height, mime, png_base64 }`; `/canvas.png` stays raw bytes.

Merged PNG always goes through `PaintCompositor.export_png` / `export_png_bytes` (no second render path).

## Notes

- Eraser **clears alpha** on content layers (not classic Color2 paint).
- Save / `canvas_png` export a **flattened** composite (visible layers over canvas bg).
- Default canvas **800×600**. Airbrush is out of v1.
