# Story and missions

**Selvedge** is sorted by colour. Chancellor Mordant keeps the four quarters afraid of each other with forged letters: each quarter believes the others wrote them. A mordant is what dyers use to make a colour permanent. Ilo, apprentice to the old dyer Oda, owns the only coat that never holds a dye. Together they take back the *real* letters, the ones Mordant hid, and deliver them to the people they were written to. Nobody is hurt. Tone: warm, sly, a little funny.

Each job runs: hub, briefing, look from a perch, a route that changes the coat, the target, the escape, the delivery. First run 10 to 15 minutes including exploring, planning and side moments; about three once known.

**The real letters.** Yellow: Marguerite the fruit seller to her brother in the harbour, begging pardon. Blue: harbour pilots offering free passage to the gardens in the dry year. Green: gardeners sending seed to the courts. Red: clerks refusing to sign the sorting law. Mordant hid all four and published forgeries saying the opposite.

## The ten jobs

| # | Job | Where | Target | Ways in (N = needs no colour) | Twist |
|---|---|---|---|---|---|
| 1 | **First wash** | Yellow | Merchant Pell's ledger, upstairs desk in the market house | *Front door*: yellow, carry the basket in. *Roof hatch* N: climb and drop to the gallery. *Side lane*: follow the porters' group through the east door in any colour while blending | Teaches walk, blend, run, climb, one sheet, one warden. The ledger shows who pays for forgeries. |
| 2 | **Before noon** | Yellow | The forged notice on the board by the well, to be swapped before the noon reading | *Through the crowd*: yellow, join the talking group by the board. *Over the lines* N: a beam from the south roof to the dyers' stand, then drop to the board while the crier looks away. *Under the washing* N: cut the line above the board from the stand, swap while the crier is under the sheet | A clock: the bell at noon. Late does not end the job; it turns into a dash to swap the crier's copy. |
| 3 | **The swinging crane** | Blue | Shipping manifest pinned in a crate on the moving crane hook | *Dockhand*: blue, wait for the crate at the quay. *Rigging* N: out along the crane's arm, where it stops over the water. *From the loft* N: it stops beside the loft roof | The crate moves on a cycle. Wind shifts cloth. |
| 4 | **High wind** | Blue | Captain Vane's mail, aboard the far ship | *Gangplank*: blue. *Masts* N: out along the north crane and over a spar to the mast. *Traders*: green or yellow with a basket is waved over the near ship and a plank, then climbs the net | Gusts push jumps and swing lines, with a warning sound. |
| 5 | **Under glass** | Green | The minutes of Mordant's meeting in the glasshouse; overhear first | *Garden door*: green (yellow then blue). *Roof ribs* N: lie on the ridge and listen through an open pane, then down inside. *Back door*: in with the watering party while blending | Listening needs you close and unseen until three lines are heard. Neighbours are nosy. |
| 6 | **The hidden book** | Green, night | Oda's dye book behind a loose brick in the house she lost | *Lane*: green, at the lamplighter's pace. *Garden walls* N: along the tops in the dark. *Glasshouse roof*: over the ridge from the tower | Lantern pools make you visible; dark hides you. The book tells of a coat made before the sorting. |
| 7 | **Running orange** | Red | The clerks' refusal, in the court registry (red tower) | *Messenger*: mix orange, run in through the gate. *Balcony* N: a beam from the court roof to the registry balcony. *Clerk* N: in step with the clerks | Orange may run; stopping to stare gives you away. |
| 8 | **The letter-writer** | Red | Free Tamsin Quill, who was made to write the forgeries, from the jail | *Visitor*: red, with the bread basket. *Skylight* N: over the towers, through the roof. *Messenger's order*: orange, with a forged release | She comes with you: she takes the streets while you draw the wardens over the roofs. |
| 9 | **The Purple Room** | Red Dome | The sealed letter on the judges' round table | *Purple*: red cloth then blue within ten seconds, walk in, bow, swap. *Balcony* N: up a ladder on the east side to the painters' screen, then in while the judges admire a portrait. *Loud*: orange through the front door at a sprint | Follows the six-panel storyboard. Leaving, it rains: 3x drain and a drip trail, all the way home. |
| 10 | **Everyone's colours** | The square | Read the four letters aloud under Mordant's balcony | *Through the crowd*, *over the roofs* N, *by the dome stair* | Quarters whose letters you delivered fill the square, out of their colours. Ilo's coat is the last made before the city was divided. The chase runs through the crowd; people open and close around you. Mordant is left alone in a square where nobody wears a colour he chose. |

If a way fails you are not sent back: you lose your colour, the hunt starts early, the target is still there.

## Washing days

Every job has three days: what hangs wet, weather, wind and patrols differ, and every way in must work on every day (tested). Never offer a day on which the needed primaries hang wet nowhere reachable.

## Rewards

Flask after 2 (one splash of a dye picked in the hub), line hook after 4 (reach lines 1.5 m further, ride faster), rain wax after 6 (60 s). Mixes go on the laundry wall when first made.

## Definition schema

`game/missions/defs/<id>.gd` with `static func data() -> Dictionary`, listed by `MissionDef.all()`. The schema is in the headers of `game/missions/mission_def.gd` (stages, ways, days), `mission_cast.gd` (people, parties), `mission_zone.gd` (who may be where) and `mission_thing.gd` (what can be used). A def may also have static functions `setup(r)`, `tick(r, dt)`, `entered(r, stage)` and `rang(r)`. Never keep a lambda in the data: it crashes the engine on exit. Name a static function instead.

## Running a job

`game/missions/play.tscn` builds the day and starts the job. For tests and pictures:

    godot --path game res://missions/play.tscn -- --job=<id> --day=<0..2> --route=<id> --bot --shot=<path>@<seconds>

Also `--stage=<n>`, `--dye=<name>`, `--mode=<n>`, `--crowd=<n>`, `--view=x,y,z,x,y,z`, `--light`, `--quiet`. Use `--fixed-fps 60` with `--shot`.

Every way of every job on every day is played by a bot in `game/tests/sim/test_missions.gd`, one test each (about ten seconds; use `--shard=i/n`). `test_mission_trouble.gd` cuts the washing, catches Ilo and resumes at each stage. A new way needs its three tests there; `test_mission_defs.gd` complains otherwise.
