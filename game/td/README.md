# Annotation TD

Local tower-defense dogfood for the IoC / annotation stack.

## Run on your PC

1. Open this repo in Godot **4.8** with the custom user-annotations build.
2. Project already uses `IOCMainLoop`.
3. Set **Project → Project Settings → Application → Run → Main Scene** to  
   `res://game/td/td_main.tscn`  
   (or open that scene and press Play Scene / F6).
4. First open needs an import so `IOCMainLoop` lands in the global class cache  
   (`godot --path . --headless --import --quit`).
5. Play.

CI / addon demos keep `res://samples/ioc/demo.tscn` as the default main scene in `project.godot` so GUT stays undisturbed. Switch main scene locally when you want the TD.

## Controls

| Input | Action |
| --- | --- |
| 1 / 2 / 3 | Select Arrow / Cannon / Slow |
| Left click empty cell | Buy selected tower (costs gold) |
| Left click tower twice (or **U** / Upgrade) | Spend gold to upgrade (3 levels) |
| Esc | Pause / resume |
| Pause → Save | Write slot `td1` |
| Menu Continue | Load slot `td1` |

## Economy

Kill creeps → gold → buy towers → upgrade towers (no sell).

## Modulith seams

- `TdBattle` / `td_main` = thin shells only
- `TdBattleLoop` = combat-step application service
- `TdMenuController` + `TdMenuModel` + `TdMenuView` = main menu MVC
- `TdOverlayController` + `TdOverlayModel` + `TdOverlayView` = pause/end MVC
- `TdPauseInput` = ALWAYS input adapter for Esc only
- `TdTowerField`, `TdWaveDirector`, `TdWallet`, `TdMatchFlow` = run-domain modules
- `TdHudController` + `TdHudModel` + `TdHudView` = HUD presentation module
- `TdFormat` = presentation formatter (key + English fallback; not AOP)
- `@Formatted` lives in `addons/format`; MVC `PropertyWeaver` derives getters + PropNotify dependents (set forbidden)
- `game/td/data/catalog.tres` + `waves.tres` = tower/creep/wave tables (`TdCatalogData` / `TdWaveTable`)

## Config

`TdSettings` (`@ConfigurationProperties` prefix `td`): gold, lives, grid, wave cadence, select radius, projectile speed.

`TdContentSettings` (prefix `td.content`): Resource paths to catalog + waves tables. Cadence stays in settings; **tables** are Resources under `game/td/data/`. Re-bake with `godot --headless -s res://game/td/tools/bake_td_data.gd` after editing the bake script, or edit the `.tres` in the inspector.

## Framework surfaces used

| Mark / lib | TD use |
| --- | --- |
| `IOCMainLoop` | Boot + discover |
| `@ConfigurationProperties` | `TdSettings` from `td.cfg` |
| `@RunScope` / `Runs` | Wallet, towers, waves, match flow, HUD model |
| `@Persist` / `@Serialize` / `SaveSlots` | Mid-run save; Continue sets `pending_slot`, `SaveContinueHook` loads on battle open before `@SceneScoped` (nested `@Pooled` `TdTower` via `body_parent`) |
| `@OnSceneEnter` | Run products bind the `TdBattle` root (pool parent / mouse space) — no manual `bind_world` from the scene |
| `@Pooled` / `@OnRelease` | Creeps, towers, shots |
| `@Process` | Waves, match flow, HUD sync |
| `@EventListener` | Kills, leaks, run over |
| FSM (`@StateMachine`, `@OnEnter`) | `TdMatchFlow` |
| MVC (`@Model` / `@View` / `@Controller` / `@Bind` / `@Property`) | Menu, pause/end overlay, HUD |
| `@UnhandledInput` + `@OncePer` | Play clicks / hotkeys |
| `@ProcessMode(ALWAYS)` | `TdPauseInput` Esc while tree paused |
| `@TweenPlay` | Tower place pop |
| `@Logged` / `@Timed` | Wave finish / creep move hotspot |
| `@Inject` / `@SceneScoped` / `@Eager` / `@Ready` | Menu + battle wiring (painted nodes take `@Inject`; HUD arms in `@Ready`) |
| Catalog cooldown | Per-tower fire (data-driven; not a fixed `@Cooldown` string) |
