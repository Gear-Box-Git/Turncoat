# Performance

The target is 60 frames a second at 1920 x 1080 on a mid-range PC, with room to spare: 14.5 ms for a heavy frame. **Nobody has yet measured this game on a real graphics card.** Everything below is counted, not timed. The counts come from a software renderer, which draws the same things but says nothing about speed.

## Measuring

`Turncoat --measure` (from source: `godot --path game -- --measure`) runs about ninety seconds along a fixed way through the market, over the roofs, the harbour, rain, the lanterns at night and the Red Dome, with 76 townsfolk and 10 wardens about their day. It uses the quality and sharpness that are set, without waiting for the screen.

The option is not called `--benchmark` because the engine has one of that name and does not pass it on.

It reports the average, the 1% low (the slowest hundredth of the frames, averaged), the worst frame, how long the start page prepared shaders, the loading time and what it went on, the graphics card, the driver, the picture size and the quality. The same text goes to `benchmark.txt` in the game's data folder. It names the hardware, never the owner or a path.

| Option | What it does |
| --- | --- |
| `--measure-seconds=20` | a shorter run |
| `--measure-quit` | ends the game afterwards |
| `--measure-cold` | leaves out the warm-up, to see what it saves |

The first six frames after each jump of the view are left out, because the game never jumps like that. The suggested quality takes the time that nine heavy frames in ten keep under, and scales it by `Quality.COST`. Those factors are estimates. Replace them once there are runs from real cards at two or more levels.

## What each level spends

The table in `game/world/quality.gd` is the only place these are set.

| | 0 Low | 1 Medium | 2 High | 3 Very high |
| --- | --- | --- | --- | --- |
| Meant for | older built-in graphics | built-in graphics | GTX 1660 and alike | faster cards |
| Sun shadow | 2 passes, 40 m, 2048, hard | 2 passes, 60 m, 2048, soft | 4 passes, 110 m, 4096, soft | 4 passes, 160 m, 6144, softer with distance |
| Sun shadow seen from the roofs | 80 m | 110 m | 110 m | 160 m |
| Darker corners | painted in | painted in | SSAO | SSAO, SSIL |
| Room lamp shadows | none | none | 2048 | 4096 |
| Edges | FXAA | FXAA | 2x MSAA | 4x MSAA |
| Slanted textures | 2x | 4x | 8x | 8x |
| Full-screen passes | tone, FXAA | tone, FXAA | tone, half-size SSAO, glow, half-size reflections while wet | tone, SSAO, SSIL, glow, reflections, volumetric haze |
| Rain | 1,600 streaks | 2,400 | 5,200, rings in puddles | 8,000, rings in puddles |
| Textures and buffers, 1080p | 112 MB | 112 MB | 251 MB | 555 MB |
| Meshes | 61 MB | 61 MB | 62 MB | 62 MB |

Draw calls (seen + shadow) at the middle of each part of the benchmark, 1080p, without people:

| | 0 | 1 | 2 | 3 |
| --- | --- | --- | --- | --- |
| Market | 343 + 39 | 343 + 46 | 337 + 130 | 343 + 109 |
| Over the roofs | 535 + 31 | 535 + 47 | 535 + 122 | 535 + 171 |
| Harbour | 111 + 22 | 111 + 27 | 111 + 62 | 111 + 56 |
| Rain | 419 + 50 | 419 + 66 | 419 + 254 | 419 + 282 |
| Lanterns at night | 356 + 64 | 356 + 70 | 358 + 207 | 356 + 250 |
| The Red Dome | 293 + 53 | 293 + 71 | 293 + 226 | not counted |

Triangles run from 0.4 to 1.2 million seen, the same at every level. Shadows add 0.1 to 0.35 million at levels 0 and 1, and up to 1.2 million at level 2. The market and night rows of level 2 were taken a step to one side of the others. `tools/city/view.gd` with `{"bench": 1}` counts a level again.

People add most in the shadow passes. With the benchmark's 86, level 2 draws 464 + 362 in the market and 447 + 552 at the Red Dome.

## What was cut, and why

- **SSAO at Medium.** Props already have painted contact patches, so it cost a pass and three buffers for little.
- **MSAA at Low and Medium.** Built-in graphics share the processor's memory, and MSAA doubles the traffic. FXAA needs one pass.
- **Two of four shadow passes at Low and Medium.** The two passes over 60 m look the same in the streets.
- **Shadow edges that soften with distance at High.** They search the shadow map twice for every pixel. Very high keeps them.
- **Full-size reflections and SSAO at High.** Half size looks the same on wet stone.
- **Rings in puddles at Low and Medium.** Two layers of cells for every wet pixel.

## What Low and Medium do instead

None of this is a full-screen pass.

- **A soft dark patch under everybody within 32 m** (`FootShadows`), up to 48 in one draw call, at every level. Without it people hovered in the shade and in rain.
- **Painted corners.** Without SSAO the city's own shaders darken walls under ledges, and paving along the foot of walls. `Weather` turns it on through the `corners` value.
- **A longer sun shadow above 8 m.** From a roof the streets used to have no shadows at all on Low, because the nearest one is further than 40 m away. The reach goes back 2 m lower, so that it does not flicker between the two on a ledge.
- **A longer fade at the end of the shadow**, so that shadows do not pop in as you walk.

## The processor

### Whole jobs

`python3 tools/perf/jobs.py --godot <godot>` exports the game and lets the bot play all ten jobs in it, day 1, three times each, with a stopwatch on every frame. `--jobs under_glass --passes 1` is a quick look, `--read --out <folder>` prints the table again. With `--at-once 2` it took 17 minutes here.

It counts everything the processor does in a frame while playing: scripts, physics, people, figures, HUD and sound. **It does not count** handing the picture to the graphics card, compiling shaders, or loading. Those need a real card. The bot's own thinking is taken out.

A job runs the same way every time, frame by frame. So each part of a frame counts with its fastest of three times, which drops what the shared machine was doing besides. A single run shows a 99th percentile of 12 to 15 ms for the same frames.

The aim is a 99th percentile under 6 ms and no frame over 25 ms. **It is not scaled.** The machine is a four-core share of a server processor at about 3.8 GHz, near a mid-range desktop, so its times are held to the aim as they are. The script also times a fixed piece of work once a second (0.076 ms at best here), to compare another computer with this one.

Two rounds, day 1, three runs each:

- **Side by side:** the first minute of each job in the build before any of these changes and in the newest one, both running at the same moment, so that the machine's moods hit both.
- **Whole jobs:** every job to its end in the newest build.

| ms a frame | Median before | now | 99th before | now | Whole job, 99th | Whole job, worst |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| first_wash | 5.2 | 4.1 | 8.5 | 6.2 | 6.9 | 13.6 |
| before_noon | 4.9 | 3.7 | 8.0 | 6.0 | 6.4 | 10.8 |
| swinging_crane | 5.3 | 4.1 | 9.3 | 6.3 | 6.7 | 13.8 |
| letter_writer | 5.0 | 4.0 | 8.4 | 6.1 | 6.9 | 12.7 |
| hidden_book | 5.0 | 3.9 | 8.8 | 6.3 | 6.7 | 13.6 |
| purple_room | 5.3 | 4.2 | 8.6 | 6.3 | 6.6 | 20.1 |
| under_glass | 5.6 | 4.3 | 9.5 | 6.7 | 7.3 | 12.9 |
| high_wind | 5.2 | 4.0 | 9.3 | 6.7 | 7.0 | 11.1 |
| running_orange | 5.4 | 4.1 | 9.6 | 6.8 | 7.1 | 11.9 |
| everyones_colours | 6.9 | 4.8 | 12.5 | 7.6 | 8.0 | 21.7 |
| **All ten** | 5.3 | 4.1 | 9.6 | 6.6 | 7.3 | 21.7 |

"Before" is pull request 61 on the main of that day. "Now" has a newer state of 61 and pull requests 77 (not merged at the time) and 82 to 85: a cheaper crowd, sounds unpacked beforehand, signs and bubbles that are kept, kept dye drops, and cloth that rests. The jobs of 61 changed a little in between, the last one a lot.

**The hitch aim is met. The 99th percentile is not proven yet:** it misses 6 ms in this round, but the machine was slower than usual. The fixed piece of work took 0.13 ms in the middle, against 0.09 two hours earlier, when the "before" build came to 8.1 ms and not 9.6. Compare builds only side by side, and look at the pace the script prints.

What made the crowd cheaper: a real figure stays in the tree and is no longer moved from person to person (0.6 ms down to 0.04 each time); people behind the camera or beyond 28 m walk every other step; nobody is drawn behind the camera; the rumour is worked out only while there is one.

The dearest frames of the whole jobs. Nearly all are moments when a job moves on: it saves, sets a new goal and puts up signs in one frame.

| ms | Where | What was running |
| ---: | --- | --- |
| 21.7 | everyones_colours, 456.5 s (0.2, 18.5, 17.3) | three sheets are made at once at the end |
| 20.8 | everyones_colours, 348.6 s (3.9, 0.4, 19.1) | the job moves on, a shout reaches 16 people, two bubbles |
| 20.1 | purple_room, 132.1 s (-8.8, 9.6, 10.9) | the job moves on and the weather changes with it |
| 16.4 | everyones_colours, 380.6 s (-16, 0, 21) | the job moves on, a shout reaches 11 people, two bubbles |
| 14.8 | everyones_colours, 247.3 s (-12, 0, 21) | the job moves on, a sheet is made and dyed |

### One part at a time

`godot --headless --fixed-fps 60 --path game -s "$PWD/tools/city/cpu.gd"` puts the benchmark's 86 people in the market and times frames with one thing switched off at a time. Compare only runs on one computer: the numbers below are from a shared four-core machine, and wander by about 0.2 ms.

| Dearest five, ms a frame | Before | Now |
| --- | --- | --- |
| Crowd: walking, thinking, seeing | 1.4 | 0.7 |
| Figures: posing the skeletons | 1.0 | 0.9 |
| Cloth: swing, wetness, detail | 0.5 | 0.35 |
| Cloth: being touched | 0.25 | 0.2 |
| Sound | 0.25 | 0.25 |
| A whole frame, without drawing | 3.4 | 2.8 |

Only the crowd was changed; the other rows moved by chance. Two things made the difference. People find their neighbours in a grid of 1.2 m squares and no longer compare themselves with all 86. And with no player, on the title and in the benchmark, the camera decides who is near, where everybody used to count as near. In a job only the first helps.

## Keeping it at 60

With `hold_60` on, `FrameKeeper` looks at how long the graphics card took over 24 frames. If it falls behind, the city is drawn at 10 or 20% less sharpness, never below 50% or above the player's own setting. After four calm seconds it goes up a step if there is room. Text and menus stay sharp. It is off by default. When the processor is the slow part it cannot help.

## The freeze on a first run

Godot 4.7.2 can lock up for good when new shaders first arrive on several kinds of mesh in one frame. The main thread holds a shader and waits for the worker threads to compile it, while every worker waits for the same shader. All threads then sleep and the picture never changes. It needs an empty shader cache, so it strikes on a player's first run or after an update, and fewer cores make it likelier.

`FirstShaders`, called by `boot.gd`, shows every 3D shader once on one plain mesh, one a frame, before the city or anybody is made. **Do not remove it, and build nothing in 3D before it.** `test_first_shaders.gd` fails if a shader lies outside its folders. The crowd's shaders are written at run time, so they are in no folder: `CrowdFigures.one_of_each` lists a piece for each, shown after the files, and `test_crowd_cloth.gd` checks that list.

Seen with a project of 60 lines and none of our code: six new shaders, each on fifteen kinds of mesh, empty caches, software renderer, four cores.

| | Froze | Finished |
| --- | --- | --- |
| All in one frame | 3 of 3 | 0 |
| Materials made two frames earlier, nothing drawn | 2 of 2 | 0 |
| Each shader alone for a frame first | 0 of 3 | 3, one of them with two worker threads |

It has not been seen on a real graphics card.

On the very first start this step also compiles all the shaders. That took 79 to 96 seconds here, with four cores and no graphics card, and most of it says little about a player's computer:

| Caches at the start | Seconds, one run each |
|---|---|
| All empty | 96 |
| Shader text already compiled, driver's caches empty | 90 |
| All kept | 22 |

When all shaders were loaded at once, their text was compiled about 5 seconds later. The rest is 139 pipelines, built here by the software renderer. A graphics card's driver does that part, and nobody has timed it: `benchmark.txt` has a line for it.

Preparing the shaders behind the menus was tried and left out. Loading them all in the background cost one frame of about 2 seconds, but drawing each for the first time still held the menus up for up to 8 seconds here, because that is when its pipelines are built. The start page explains the wait after a second instead.

## Stutter

Behind the loading cloth, `CityWarmUp` draws the city in every weather, the dome, dye drops, a sheet in motion and a bucket of water, then waits until no more shaders are being made. In a six second software run, 20 were made on the way without it and 2 with it. In neither did a frame have to wait for one, because Godot shows a general shader meanwhile. The report gives both numbers, so a real card can confirm it.
