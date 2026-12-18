# Paint (MS Paint clone dogfood)

PackedScene showcase for annotation-addon **IoC + MVC + MCP**.

Design / decisions (Library SoT): Project Library `docs/ms-paint-clone-design.md` (P1–P12 locked).

## Run

Use annotation-fork Godot (`jaeckl/godot` `custom`) with this addon project:

```bash
godot --path . res://game/paint/paint_main.tscn
```

CI keeps `run/main_scene` on `samples/ioc/demo.tscn`. Point the main scene at `game/paint/paint_main.tscn` locally when dogfooding.

## MCP

Paint tools live on `@McpServer` class `PaintMcp` (not on MVC controllers). Enable stdio MCP with `mcp/enabled=true` (default **false**). In-process tests use `McpTestClient` under `game/paint/test/`.

## Notes

- Eraser **clears alpha** on content layers (not classic Color2 paint).
- Save exports a **flattened PNG** (`user://paint_export.png` from the Save button).
- Default canvas **800×600**. Airbrush is out of v1.
