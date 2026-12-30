# City layouts

A layout is a plain dictionary returned by `static func data() -> Dictionary` in `game/world/layouts/<name>.gd`. `City` reads `square`, `yellow`, `red`, `blue` and `green` and builds everything from them. `LayoutKit` (`layout_kit.gd`) has helpers that fill the dictionary; use those rather than writing entries by hand.

Metres, X east, Z south, ground at y 0. A floor is 3.2 m. Sides: `0` south (+z), `1` east, `2` north, `3` west; `yaw` is in degrees unless noted, 0 faces south. Dyes are `Dye` values.

## Day

`City.build(day)`, every key optional:

| Key | Meaning |
| --- | --- |
| `index` | 0..2, the washing day; picks `days` and `variants` |
| `wash` | dyes that are wet today, `[Dye.RED]` |
| `weather` | `clear`, `overcast`, `rain`, `dusk`, `night` |
| `wind` | 0..1 |
| `only` | layout names to load, for tests and small scenes |
| `backdrop` | `false` leaves out the houses beyond the walls |
| `profile` | prints build times |
| `job` | mission id: adds that job's furniture from `layouts/jobs.gd` |

## Layout keys

| Key | Entry | Helper |
| --- | --- | --- |
| `quarter` | `Quarter` value: colour and pattern of roofs, bands, cloth | `LayoutKit.new(quarter)` |
| `buildings` | see below | `house(id, x0, z0, x1, z1, floors, roof, opt)` |
| `beams` | `{a, b, links?}` walkable timber; `links` = two building ids | `beam(a, b, at)`, `stub(id, side, at, y)` |
| `spars` | `{a, b}` timber out of reach, looks only | made by `swing` |
| `lines` | `{a, b, cloths, swing?}` | `cross`, `roof_line`, `line`, `swing` |
| `banners` | `{top, bottom, normal, w, dye, days?}` | `banner(id, side, at, w, dye, days)` |
| `awnings` | `{pos, side, w, depth, striped, dye}` | `awning(id, side, at, w)` |
| `climbs` | `{kind trellis/net/ladder, pos, side, size, building, green}`; `green` is ivy or vine. The city ties a striped white cloth to each: only these three shapes mean "climb", so never use them for looks, and give each a place to stand at both ends | `climb(id, side, at, kind, w)`; `way_up(low, high, at, kind, w)` lays a beam from a low roof and hangs the climb at its far end |
| `stalls` | `{kind a/b/c, pos, yaw, dye, awning}` | `stall(kind, x, z, yaw)` |
| `props` | `{kind, pos, yaw, dye?, scale?, n?, h?, solid?}`; `kind` is any kit piece name, or `pole pier hedge glasshouse ship rowboat crane mast pergola fountain` which also build their own colliders | `prop`, `on_roof` |
| `life` | `{kind, at}` with `kind` `gull` (a perch; two in five start free, unless `sit`), `bee`, `butterfly` or `moth` (by night) (`n`, `wide`), `drip` (`fall`), `smoke` or `hoist`. All of it keeps still when camera shake is off | none |
| `secrets` | marker ids of places no job points to. Standing there adds `found_<marker>` to `Save.data.heard` (`Secrets`), never in practice or a time trial | none |
| `grounds` | `{rect, layer}` paving patch, `grass`, `water`, ... | `ground(x0, z0, x1, z1, layer)` |
| `walls` | `{a, b, h}` free garden wall, top walkable | `wall` |
| `interiors` | `{kind market_house/jail, building}` or `{kind dome, pos}`; the building needs `hollow` | |
| `streets` | `{points [Vector2], width}` centre lines | `street(points, width)` |
| `spots` | `{kind, pos, yaw (radians), quarter, ...}` for people: `stall`, `group` (`count`), `sit`, `sweep`; `patrol` has `points` | `spot`, `patrol` |
| `flows` | `{from, to, quarter, weight}` foot traffic | `flow` |
| `markers` | `id -> {pos, yaw (radians)}` | `marker` |
| `perches` | positions to look from; also markers | `perch(id, building)` |
| `variants` | day index (`0`..`2`) or weather name -> `{key: [extra entries]}`, added to the lists above. City looks for the day's weather name first and uses the index only if that name is missing, so an entry for `"dusk"` replaces the index entry of every dusk day: use one kind per layout. Only lists can be extended, not `markers`. The layout tests read the lists without variants, so run the jobs of each day too | `DayKit.on(k, day, func() -> void: ...)`: the same helpers, for one day only. Blue and green use `_day` in their layout files |

The foot of every house and garden wall needs no entry: `CityFoot` lays gutters, base courses, weeds, dirt and puddle hollows from `buildings`, `walls`, `streets` and `grounds`. `CityGrowth` puts weed-grown holes in tiled roofs, away from chimneys, and ivy on some house corners; the ivy ends 3 m up, so it never reads as a way to climb. What shows through a window is `shaders/window.gdshaderinc`, steered by the window's seed.

`interiors` also takes `{kind "landmark", building, make}`: `CityLandmarks` calls the function named by `make` in `<quarter>_landmarks.gd` (yellow and red), which draws arches, columns, tiled caps and turned stone into the merged shell, so landmarks add no draw calls. `make "tale"` hangs a small wall detail (`WallTales`: `tale`, `side`, `at`, `dye`) on the nearest clear stretch of wall.

`jobs.gd` holds what the missions add (ladders that are always there, and one layout per job). It may also use:

| Key | Entry |
| --- | --- |
| `boxes` | `{at (centre), size, layer, tint, surface, basis?}` solid blocks |
| `ramps` | `{a, b, w}` planks |
| `paths` | `[[Vector3, ...]]` ways the planner's grid cannot see, walked both ways |
| `tweaks` | `{building id: {key: value}}` changes to a building of another layout |

### Buildings

`{id, pos, size (Vector2 x,z), floors, roof, quarter, dye}` with `roof` `flat`, `gable_x` or `gable_z` (the ridge's direction). Pitch is 1 in 2. Ids are unique over the whole city. Options:

`rot` (keep 0: queries and links assume it), `base` metres raised, `parapet` height (0.55), `tint` wall colour (left out, it is one of four kinds of limewash that no house within 7 m has, `CityPalette.WALLS`), `paint` woodwork colour, `win` style `a`/`b`/`c`, `shutters`, `wear` 0..1 plaster gone, `glaze` 0..1 dyed tiles, `chimneys`, `deck` flat roof paving (`slate`, `screed`), `carpet` pattern painted on the deck, `bare` stretches of ground floor wall without windows `[[side, from, to], ...]`, `no_band` no patterned band, `plain`, `hollow` number of floors that make one empty room, `inner` its wall colour, `open`, `doors` `[{side, at (from the wall's middle), kind a/b, open}]`. `open: true` leaves a real doorway.

### Lines and cloth

`cloths` is `[{dye, t, w, h, days?}]`: `t` along the line, `w` and `h` in metres. A sheet is wet if `days` holds today's index, or, without `days`, if its dye is in `day.wash`.

- `cross(a, b, at, how, cloths)`: between facing walls. `mid` under the eaves, `low` at 3.3 m for a lane, `high` on poles.
- `roof_line(id, axis, at, cloths)`: across a flat roof, to run through.
- `stub(id, side, at, y)`: a timber under 4 m must be reachable from the street and lead to something higher. Carry on up the wall with more, about 3 m apart in height and 1 m to the side (`r23` in Red). `test_city_timbers` plays Yellow's and Red's.
- `swing(a, b, at, w)`: to swing across a street from `a`, the higher roof. The line runs *along* the street, 2.8 m above the edge and up to 3.4 m out, on two spars. Start on a flat roof or an eave, not a gable end.

## Rules the tests hold you to

`game/tests/unit/test_city*.gd`. Run `godot --headless --fixed-fps 60 --path game -s res://tests/run.gd -- test_city`.

- Buildings do not overlap; streets form one network and miss every closed building.
- Every roof in Yellow and Red has two ways on besides dropping to the street: a jump, a beam, a line or something to climb. From a flat roof, a house one floor up looks within reach; where a jump ends under its gable, add a `beam` at the lower rim and a ladder with `base` at the beam's height, both at the same `at`. A raised ladder starts over a beam or a roof, never past its edge. `test_city_run` plays all of this.
- What stands on a flat roof lies in the line from its ladder or beam to the next roof: something to vault, about 3.5 m on something to slide under (1.16 m clear), then 2 m to the edge. Leave room to walk round. `test_roof_runs.gd` plays those lines, so add yours there.
- Every quarter has 3 ways up from the ground, 2 perches, 3 swing lines, and three quarters of its roofs reachable without a line.
- Line ends touch a building, pole, spar or beam. Markers have a floor and room to stand.
- A bot running the real player takes every climb, swing and flat-roof jump, and walks each interior.
- Budget: under 1050 draw calls, shadows included, and 2.5 M primitives in view from any perch at quality 2, before people. Shadows come on top of the 2.5 M: the worst perch in Yellow comes to 3.4 M with them. `tools/city/view.gd` with `{"perches": 2}` counts them.
- Hanging cloth is drawn together: whatever differs between sheets is an instance uniform in `cloth.gdshader`. Small pieces cast one merged shadow for each 48 m chunk (`CityBatch`), from their coarser outline if they have one; above 300 triangles their loose bits cast as small pyramids.

## What the builder gives back

`streets` (`StreetGraph`, bent round obstacles, with roof nodes, beams and climbs), `roof_links` `[{a, b, kind walk/climb/jump/beam, gap, rise}]`, `marker(id)`, `has_marker(id)`, `markers()`, `cloths()`, `spots()`, `flows()`, `perches()`, `buildings()`, `occupied(point, grow)`, `is_wet(entry)`, `weather.change(look, seconds, wind)`, `fx.splash(at, velocity, dye)`, `fx.drip(...)`, `City.render_stats()`, `build_ms`, `indoors(point)`, and `light_at(point)`: 1 in daylight, about 0.1 in the dark between lanterns at night, up to 1 beside one.

## Looks

`tools/city/textures.py` and `foliage.py` paint the textures, `build_kit.py` builds the pieces with Blender's Python module. Run `godot --headless --path game --import` afterwards. All pieces share the layers in `shaders/city_common.gdshaderinc`; near windows, tiles and ridges swap to flat twins beyond 44 m. `CityMaterials.set_env` reaches every city material: `wetness`, `rain`, `night`, `wind`, `boost` (bold patterns). `tools/city/view.gd` takes stills of chosen views in any weather and quality.

`PERFORMANCE.md` lists what each quality level draws and spends; the numbers live in `game/world/quality.gd`.

### Light in the streets

`Weather.LOOKS` holds the numbers for each kind of day. `amb` is how much of the sky's light reaches the shade. `StreetShade` draws a small map of how shut in each place is, at the ground and above each storey, from the layouts' own houses, so a new house shades its street without any more work. `street_light()` in `city_common.gdshaderinc` reads it: less sky deep down, and a little of the sun's colour on upper walls that face a lit one. It costs one texture read. Rooms switch it off.

## Far versions of kit pieces

A piece whose name is in its kit file's `LEVELS` is built three times by `tools/city/build_kit.py`: as drawn, `name__1` and `name__2`, each with fewer sides and without the smallest parts. `CityKit` folds the far ones into the same mesh, so the engine changes over by size on screen, near 20 m and 65 m at 1080p, and no draw call is added. Pieces with fewer than a few hundred triangles are not worth it.
