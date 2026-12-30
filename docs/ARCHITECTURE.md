# Architecture

Godot 4.7.2, GDScript, Forward+ with Jolt. `game/` is the Godot project; `tools/` holds the generators that make every asset; `docs/` the design record.

| Folder | Holds | Rule |
|---|---|---|
| `game/core` | Dye, CoatState, Suspicion, RumourNet, Quarter | No nodes. Unit tested. |
| `game/autoload` | Events (signal bus), Settings, Save, Game (shared refs, difficulty table) | Talk through `Events`; find things through `Game`. |
| `game/player` | Player controller, camera rig, human input, bot driver, coat visuals | Reads only `PlayerIntent`, never `Input`. |
| `game/npc` | Townsfolk, wardens, crowd manager, street navigation | |
| `game/world` | City builder, layouts, cloth, traversal nodes, weather, shaders | Layouts are data. |
| `game/missions` | Mission definitions, runner, targets | Definitions are data. |
| `game/ui`, `game/hub`, `game/audio` | Screens and HUD; the laundry; music and sound | |
| `game/tests` | `run.gd` runner, `unit/`, `sim/` (bots in real physics) | |

## Shared contracts

**Units and axes** metres, X east, Z south. Forward for characters is -Z. Floors are 3.2 m.

**Physics layers** 1 solid, 2 player, 3 npc, 4 cloth, 5 traversal, 6 interact, 7 deadly water.

**Surfaces** a collider may carry `meta surface` = `stone|tile|wood|cloth|earth|metal|grass|water`.

**Movement metrics** (levels are built to these; tests assert them)

| Metric | Value |
|---|---|
| walk / jog / sprint (run held) | 1.6 / 4.6 / 7.4 m/s |
| flat gap, jog / sprint | 3.5 / 5.5 m, +1.0 m if the edge is caught by the hands |
| step up / vault | 0.5 / 1.2 m |
| ledge reach from standing jump / with a wall run-up | 2.6 / 3.8 m |
| drop without a roll / with / deadly | 4 / 9 / over 14 m unless cloth, awning or water breaks it |

**Traversal nodes** (`game/world/traversal/`), on layer 5, each a `Node3D` in a group:
- Built in code with `Cloth.make(dye, wet, size)`, `SwingLine.make(a, b)` then `line.hang(cloth, t)`, `Banner.make_banner(top, bottom, normal, width, dye, wet)`, `Awning.make_awning(width, depth, dye, striped, wet)`, `Beam.make(a, b)`, `ClimbSurface.make(kind, size, foot, normal)`. A line to swing on hangs 2.5 to 3.1 m above the take-off and 1.5 to 3.5 m out, with 3.8 m clear below the line; it carries the runner about 6.5 m past it dry, 9 m wet, landing level with the take-off. Lower lines are easily jumped over by mistake. Awnings are `Cloth` too, so they are also in group `cloth`.
- `Cloth` group `cloth`: `dye:int`, `wet:bool`, `kind:"sheet"|"banner"|"awning"`, `line:SwingLine`, `cut()`, `uid:int`, `size:Vector2`. An Area3D on layer 4; `body_entered` by the player calls `player.touch_cloth(self)`.
- `SwingLine` group `swing_line`: `a`, `b` endpoints, `load:float` (wet cloth makes it heavier), `cut()`.
- `Banner` group `banner` (a Cloth): `top`, `bottom`, `normal`; slide from roof to street.
- `Awning` group `awning`: solid on layer 1, `striped`, `bounce()`; striped collapse after one bounce.
- `Beam` group `beam`: `a`, `b`; walkable solid 0.3 m wide.
- `ClimbSurface` group `climb`: trellis, net, ladder; box with a face normal.

**Player** `class_name Player extends CharacterBody3D`: `coat:CoatState`, `intent:PlayerIntent`, `driver` (object with `fill(intent, player, dt)`), `state:StringName`, `pace() -> CoatState.Pace`, `is_climbing()`, `is_running()`, `is_blending()`, `carrying:StringName`, `touch_cloth(cloth)`, `warp(Transform3D)`, `last_safe:Transform3D`, `set_control(enabled)`.
- States: ground, slide, balance, bow, roll, stumble, cut, caught, air, vault, mantle, wallrun, hang, climb, swing, banner, fallen. `pose_info` is documented in `player_pose.gd`.
- Also `set_group_blend(on)`, `be_caught(seconds)`, `interact_target() -> {kind, node}` (for prompts), signals `fade(alpha, seconds)`, `jumped(kind)`, `item_dropped(item)`. Things to use sit on layer 6 with `interact(player)` and optionally `can_interact(player)`. An npc may have `bury(seconds)` and `shove(velocity)`.
- `CameraRig.follow(player)`, then `player.driver = HumanDriver.new(rig)` (add both to the tree) or `BotDriver.along(steps)`; the step format is at the top of `bot_driver.gd`.
- Ledges need no markers: any solid with a near-vertical face and a top flatter than 50 degrees can be caught, vaulted or climbed. Build solids from boxes or convex shapes.

**Character visuals** `res://assets/characters/<name>.glb` (ilo, oda, mordant, warden, judge, folk_a..f) share one skeleton and `res://assets/characters/anims.res` (AnimationLibrary). `CharacterVisual` (`game/player/character_visual.gd`) wraps one: `play(anim, blend, speed)`, `set_dye(from, to, soak 0..1)`, `set_wet(0..1)`, `hand_ik(left, right)`, `clear_ik()`.

**City** `class_name City extends Node3D`: `static build(day:Dictionary) -> City`, `streets:StreetGraph`, `marker(id) -> Transform3D`, `cloths() -> Array`. Layout files live in `game/world/layouts/<quarter>.gd` as `static func data() -> Dictionary`.

**People** `class_name Npc extends CharacterBody3D` group `npc`; `Warden extends Npc` group `warden`; `Crowd` owns `RumourNet`, spawning, sight checks and barks.

**Input** Actions live in `game/ui/bindings.gd` (`Bindings`) and are written into the InputMap by `Settings`; never add them to project.godot. `move_forward/back/left/right`, `look_up/down/left/right` (pad stick; the mouse is read directly), `run`, `jump`, `slide`, `let_go`, `walk`, `interact`, `look_closer`, `mark`, `look_back`, `tool_flask`, `tool_hook`, `tool_wax`, `pause`. `slide` and `look_closer` share LT: look closer when still on a perch. `Settings.device` / `device_changed` say what was touched last.

**HUD** `Hud` (`game/ui/hud.tscn`) needs only `Events`, `Game.player`, `Game.suspicion`; all may be null.
- `Events.prompt([[action, text], ...])`; an action may be prefixed `hold:` or joined `run+jump`; `move` and `walk` draw the stick or the move keys. `[]` clears.
- `Events.callout(node, text, kind, seconds)`: one per node; `seconds <= 0` stays until the same node is sent an empty text. A node may carry `meta callout_offset: Vector3` for the dot.
- Optional duck-typed reads: `player.looking_closer: bool`; `npc.attention: float` 0..1 (staring) for the arrows.
- Pause, results and the hub talk back with `Events.mission_event`: `&"restart_checkpoint"`, `&"give_up"`.
- `Loading.begin(title)`, `Loading.progress(0..1)`, `Loading.done()`. A scene with `var loading_progress: float` keeps the screen up until it reaches 1.

**Missions** `MissionDef.all()`; `MissionRunner` drives objectives; each route in a definition is also a bot script used by `tests/sim`.
- `Play` (`game/missions/play.tscn`) builds the day and joins city, player, crowd, camera, HUD and runner; set `cfg` before adding it, wait for `ready_to_play`. `Game.mission` is the runner.
- `RoutePlanner.new(city)`: `to_point(from, to, opt)`, `to_dye(from, dye, coat, opt)` return `{ok, steps, seconds, end, cloths}`; `steps` feed `BotDriver.along`. `RouteBot` plays a whole job.
- `Game.tools` is the running `MissionTools` (null outside a job): `left`, `flask`, `owned(id)`. The HUD draws it.
- `player.line_reach`: extra metres at which a line is caught (the line hook sets it).
- `Settings` key `route_lines`: dotted lines for each way in, from high roofs. Off by default.
- `SoundPool.muted`: silence; set for `cfg.light` runs, which go faster than real time.

## Working rules
- Static typing everywhere. Keep files under ~500 lines.
- Everything generated must be reproducible from `tools/` and logged in `CREDITS.md` with its source and licence.
- `godot --headless --path game -s res://tests/run.gd -- <filter>` before every commit.
