# People and wardens

Wardens hunt a **description** (a dye), never the player. A person acts only on what they have heard or seen.

## Parts (`game/npc`)

| File | Job |
|---|---|
| `crowd.gd` | Owns everyone; one `step()` a tick. Reads the player, runs the parts below, sealed rooms, talking-circle blend, sticks. |
| `crowd_sight.gd` | Who sees the player; attention into `Suspicion`; witnesses of a change. |
| `hunt.gd` | Last seen place, drips, roles, giving up, the catch. |
| `crowd_spawner.gd` | Numbers, spots, flows, moving far people out of sight. |
| `crowd_voice.gd`, `barks.gd` | Who may speak when; the lines. |
| `npc.gd` | Walking, getting unstuck, script API. `townsfolk.gd` and `warden.gd` extend it. |
| `street_graph.gd` | Streets, roofs and climb links. |
| `dev/` | `CrowdRig` and `MockPlayer` for tests. |

## Setting up

```gdscript
var crowd := Crowd.new()
add_child(crowd)
crowd.setup(StreetGraph.from_data(data), spots, flows, seed)
crowd.spawner.populate(80, 8)   # total, of which wardens
```

- Graph: `nodes [{id, pos, roof?}]`, `edges [{a, b, width?}]`, `climbs [{a: street, b: roof}]`. `a`/`b` are ids or indices. `islands()` must be 1. Edges should run clear of stalls; width is the free width. Put the two ends of a climb within about 2 m of each other on plan: people go straight up, then over.
- Spots: `{kind, pos, yaw, quarter?, count?}` with kind `stall|group|sweep|sit`, or `{kind: "patrol", points: [...]}` for a warden's round. Yaw 0 looks to -Z. Keep each circle at `count` 4 so three always stay.
- Flows: `{from, to, quarter?, weight?}`, walked both ways.
- Looks: `NpcLook` uses `CharacterVisual.create(name, true)` once it has `play()` and the model exists, else a stand-in. Clips asked for: `idle walk jog sprint climb talk browse sweep sit stare whisper look_up point shout throw look_about stumble struggle`; missing ones fall back. A node called `*helmet*` in the warden model rolls off when buried.
- Optional: `exits[quarter] = Vector3`, `add_sealed_room(id, centre, size)`.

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
| Sight budget | 20 people and about 12 rays a tick | `crowd_sight.gd` |
| Least time from Noticed to a shout | 1.2 s | `WARNING` |
| Rumour | 6 m, 1.6 s a person: about 3.7 m/s; news dies at 75 s | `rumour_net.gd` |
| Shout: warden / townsperson | 14 / 7 m | `crowd.gd` |
| Warden chase / search / roof / ladder | 5.6 / 3.0 / 2.0 / 0.7 m/s | `warden.gd` |
| Hunt goes cold | 26 s unseen, once someone has looked there (47 s regardless) | `hunt.gd` |
| Catch | 0.95 m; then doused, 1.4 s later out; 4 s nobody minds | `warden.gd`, `hunt.gd` |
| Think rate near / mid / far | 10 / 4 / about 1 Hz (28 m, 60 m) | `npc.gd`, `crowd.gd` |

## Tuning

`Game.tune()` scales by difficulty: `notice` fills suspicion, `warden_speed` moves them (keep the result between jog 4.6 and sprint 7.4), `reaction` stretches the warning and shortens the hunt when high, `seen_limit` is the changes before Washed. If the rumour should be harder to outrun, change `PASS_DELAY` or `HEAR_RADIUS`; tests hold it between a walk and a run.

Cost is in `Crowd.cost_ms`. Tests: `run.gd -- test_crowd` and `-- test_npc`.
