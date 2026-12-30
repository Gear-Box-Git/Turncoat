# People and wardens

Wardens hunt a **description** (a dye), never the player. A person acts only on what they have heard or seen.

## Parts (`game/npc`)

| File | Job |
|---|---|
| `crowd.gd` | Owns everyone; one `step()` a tick. Reads the player, runs the parts below, sealed rooms, talking-circle blend, sticks. |
| `crowd_sight.gd` | Who sees the player; attention into `Suspicion`; witnesses of a change. |
| `hunt.gd` | Last seen place, drips, roles, giving up, the catch. |
| `crowd_spawner.gd` | Numbers, spots, flows; adding and removing people. |
| `crowd_refill.gd` | Keeps the streets round the player full; who is too busy to mind; unsticking. |
| `crowd_scenes.gd` | Small life: a carried sheet, a chase, washing, a warden's apple. |
| `crowd_view.gd` | What the player's camera could see just now. |
| `crowd_mass.gd`, `crowd_knots.gd` | A full square: cheap bystanders, their places, stepping aside. |
| `crowd_voice.gd`, `barks.gd` | Who may speak when; the lines. |
| `npc.gd` | Walking, getting unstuck, script API. `townsfolk.gd` and `warden.gd` extend it. |
| `npc_look.gd` | What a person seems to be doing: words to clips, dye, gaze, mood, what is in the hands, the helmet. |
| `crowd_figures.gd`, `pose_bake.gd` | Drawing everybody: a few real models close up, the rest from baked poses. |
| `street_graph.gd` | Streets, roofs and climb links. |
| `dev/` | `CrowdRig` and `MockPlayer` for tests; `street_count`, `route_count` (who is in the picture), `figures_view`, `moment_view`, `scenes_view`, `crowd_view` (captures). |

## Setting up

```gdscript
var crowd := Crowd.new()
add_child(crowd)
crowd.setup(StreetGraph.from_data(data), spots, flows, seed)
crowd.spawner.populate(80, 8)   # total that matters to a hunt, of which wardens; `FULLER` times as many townsfolk stand about
```

- Graph: `nodes [{id, pos, roof?}]`, `edges [{a, b, width?}]`, `climbs [{a: street, b: roof}]`. `a`/`b` are ids or indices. `islands()` must be 1. Edges should run clear of stalls; width is the free width. Put the two ends of a climb within about 2 m of each other on plan: people go straight up, then over.
- Spots: `{kind, pos, yaw, quarter?, count?}` with kind `stall|group|sweep|sit`, or `{kind: "patrol", points: [...]}` for a warden's round. Yaw 0 looks to -Z. Keep each circle at `count` 4 so three always stay.
- Flows: `{from, to, quarter?, weight?}`, walked both ways.
- Looks: a person's code sets `look.play(word)`; `NpcLook` turns the word into a clip (`CharacterVisual.clips_for`, and a few of its own). A node called `*helmet*` in the warden model rolls off when buried.
- Optional: `exits[quarter] = Vector3`, `add_sealed_room(id, centre, size)`.

## Drawing

The nearest 8 people within 8 m (14 m for named ones) are real `CharacterVisual`s, lent from a pool: three of each model (one of a named one) are built behind the loading cloth, at most one is lent a frame, and all stay in the tree beside the drawing, hidden while nobody needs them. Moving one to another parent makes it look up its bones again, 0.6 ms each time. Everybody else is drawn from baked poses: `PoseBake` writes every clip of a model to a texture once, and `CrowdFigures` draws all people of a model with one multimesh at middling distance (to 24 m), one far off (to 150 m) and one for shadows (45 m). Beyond 35 m a person's pose and place are renewed every other frame, and whoever is behind the camera only casts a shadow. The baked shader is made at run time from the text of the near one, so a change to the character shaders carries over. Props have multimeshes of their own. Nothing is drawn or baked in headless runs (`CrowdFigures.on`). `CrowdFigures.one_of_each(host)` lists every shader's piece for the step that shows them at the start.

## Full streets

About three quarters of the free townsfolk are kept within 45 m of the player, a little ahead of a runner. Those left more than 50 m behind are put down round a corner near the player as somebody new (`Townsfolk.become`): the quarter they now stand in, its dye and eyesight, no news, no reactions. One place is tried a tick, so it costs the same at any speed and still keeps up with a sprint.

- Nobody comes or goes in view. `CrowdView.covers(p)` tests the camera's frame with 2 m to spare and rays to five points of the body; within 16 m the camera's direction doesn't count. Whoever goes must have been out of view for 3 s. Without a camera (light runs) every direction counts.
- Never moved: wardens, anyone a mission has scripted, anyone being asked or reacting, and the last three of a talking circle within 62 m.
- `crowd.refill.moved(npc, from, to)` tells of every move, unsticking included. `spawner.recycling = false` turns it all off.
- More people, the same pressure. Everyone over the number asked for in `populate` is `extra`: they fill wide streets where the player can see them, glance up within 3 m, see a change of coat only within 2.5 m, and carry no rumour. Of the rest only a few **mind** strangers at full range (`THIN`); the others are `busy`: they notice what is within 3 m in front of them and count for less. They do hear and pass on rumours. Measure before changing these: attention a second, the share of time with a witness, and who knows ten seconds after a shout.

## Small scenes

`crowd.scenes` puts five more people (`spawner.add_extra`) near the player in a full crowd: two with a sheet between them, who walk in file where it is narrow or Ilo comes running; two children who take turns to catch each other and have no body to bump into; one at a drying rack, which stands by a wall, clear of doors and ways. A calm warden near a stall now and then stops for an apple, and drops it at any trouble. A model name ending in `:child` is that model baked small with a larger head; it never gets a real figure.

## Clothes

`NpcLook.cloth(dye, who)` fades or deepens the dye from person to person. `FADED` and `DEEP` hold how far each dye may go before some eye, with or without the colour filters, takes it for another; `test_crowd_cloth` checks it. `CharacterVisual.vary` gives a third of them the dye's sign woven all over. `NpcLook.HABITS` says how many in each quarter wear shawls, which cut of coat, shirt sleeves or a dyed apron: white aprons in the market, shawls in the courts, sleeves up in the gardens. Shirt sleeves never go with a shawl or a white apron, or too little dye would show.

## A full square

```gdscript
crowd.gather(Vector3(-8, 0, 8), 27.0, 120, [Quarter.YELLOW, Quarter.RED])  # centre, radius, how many, whose colours
crowd.part_for_player = true                 # open ahead of a runner, close behind; wardens are held up
crowd.mass.keep_clear = [[step, 2.0]]        # before gather: places to leave free
crowd.mass.recolour(Quarter.RED, Dye.GREEN)  # in a ripple from the player outward
crowd.mass.blocks(pos)                       # 0..1, how much people are in the way there
crowd.disperse()
```

Bystanders are not `Npc`s: no body, no eyes, no rumour, not in `crowd.people`. In the first second of a crowd's life they are simply there; later, places out of view are filled at once and the others are walked to from round a corner. `gather` again moves them and makes up the number. Set `crowd.mass.figures = false` for runs without pictures.

## Townsfolk

Stroll, shop, talk in a circle, sweep, sit, carry. Over that a reaction, a higher one replacing a lower: glance, stare, whisper, step aside, look up, point.

## Wardens

`PATROL → NOTICE → SHOUT → CHASE → SEARCH ⇄ FOLLOW (drips) → RETURN`, plus `BURIED` and `HOLD` (a catch).
In a chase the nearest is LEAD, others FLANK to the street ends ahead; with the coat on a roof two CLIMB and the rest wait BELOW. SEARCH walks to the last seen place, looks about, asks someone, tries nearby corners. They stop chasing 2.5 s after the last sighting by anyone who knows the description.

## Numbers

| What | Value | Where |
|---|---|---|
| Sight: folk / green quarter / warden | 18 / 26 / 26 m; x0.35 when the player blends | `npc.gd`, `crowd_spawner.gd`, `warden.gd`, `crowd_sight.gd` |
| Half angle: folk / green / warden / warden hunting | 65 / 75 / 65 / 80 degrees; 2 m all round | same |
| Still on a roof | townsfolk see a coat that isn't moving up there from 10 m; wardens as ever | `crowd_sight.gd` |
| Dark | between lanterns at night sight shrinks to 45%; from light 0.5 up (all day, rain, dusk) nothing is lost. Read from `City.light_at` 4 times a second | `crowd_sight.gd` |
| Busy people | see 3 m in front, weigh 0.6; near the player all but 7% of the townsfolk's number are | `crowd_sight.gd`, `crowd_refill.gd` |
| Kept near the player | 76% of the free ones within 45 m, nobody comes in nearer than 14 m | `crowd_refill.gd` |
| Runner's lane in a full square | 2.3 m wide, 1.15 s ahead, closes 0.7 s behind; wardens up to 75% slower | `crowd_mass.gd`, `warden.gd` |
| Sight budget | 20 people and about 12 rays a tick | `crowd_sight.gd` |
| Least time from Noticed to a shout | 1.2 s | `WARNING` |
| Rumour | 6 m, 1.6 s a person: about 3.7 m/s; news dies at 75 s | `rumour_net.gd` |
| Shout: warden / townsperson | 14 / 7 m | `crowd.gd` |
| Warden chase / search / roof / ladder | 5.6 / 3.0 / 2.0 / 0.7 m/s | `warden.gd` |
| Hunt goes cold | 26 s unseen, once someone has looked there (47 s regardless) | `hunt.gd` |
| Only townsfolk point at the coat | after 40 s without a warden's own sighting that no longer keeps the hunt warm | `hunt.gd` |
| Nobody gets up to a coat on a roof | they give up after 55 s, even with it in view | `hunt.gd` |
| Catch | 0.95 m; then doused, 1.4 s later out; 4 s nobody minds, and from the second catch within 90 s its warden sees nothing for 20, 40, then 60 s | `warden.gd`, `hunt.gd` |
| Think rate near / mid / far | 10 / 4 / about 1 Hz (28 m, 60 m) | `npc.gd`, `crowd.gd` |

## Tuning

`Game.tune()` scales by difficulty: `notice` fills suspicion, `warden_speed` moves them (keep the result between jog 4.6 and sprint 7.4), `reaction` stretches the warning and shortens the hunt when high, `seen_limit` is the changes before Washed. If the rumour should be harder to outrun, change `PASS_DELAY` or `HEAR_RADIUS`; tests hold it between a walk and a run.

Cost is in `Crowd.cost_ms`. Tests: `run.gd -- test_crowd` and `-- test_npc`; `test_crowd_city` walks the real city for ten minutes and fails if anyone appears in view, sticks, or stands in a wall.
