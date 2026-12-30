# Requirements log

Source of truth, in order: the *Turncoat game design* artifact, *Turncoat, made realistic*, *Turncoat art directions*, then the written brief. IDs are used in issues, tests and reviews.

## Coat
- C1 Running, sliding or falling through **wet** cloth dyes the coat. Wet shines and drips; dry does nothing and looks different.
- C2 Wet for 10 s. A second primary in that time mixes: red+blue purple, yellow+blue green, red+yellow orange. Otherwise, or on a mixed coat, the new dye replaces the old.
- C3 Dye lasts 120 s. Sprint drains 2x, rain 3x, walking 0.25x. At zero: undyed, a stranger everywhere.
- C4 Wet coats leave drips that wardens follow.
- C5 A witness to a change reports the new colour.
- C6 Orange may run unquestioned. Purple may enter sealed rooms and never hangs outside.
- C7 Two cloths at once: first contact counts, second mixes. Dye expiring in a sealed room gives 5 s grace.

## Movement
- M1 Hold run to vault, step up, climb. Press for every real jump, any direction. A miss catches something lower.
- M2 Slide banners roof to street; swing on lines (wet cloth slower and further); bounce on awnings (striped hold once); balance, hang, drop, roll.
- M3 Cut a line: buries pursuers 4 s, sheet gone for the mission.
- M4 Deadly drops return to the last safe ledge.
- M5 High perches: look closer (zoom), mark cloth, dotted route.
- M6 Gamepad (mock-ups: LT look closer/slide, Y mark, X interact/cut, A jump, B let go/bow, RT run, LB look back) and keyboard/mouse, all remappable.

## Suspicion
- S1 Calm, Noticed (locals stare first), Wanted (a shout, spreading person to person, outrunnable), Washed (three seen changes; colour ignored, water thrown, until leaving the quarter).
- S2 Wardens hunt the description. Unseen change breaks the hunt. They walk past a different coat.
- S3 Wardens: black belted coats, brass helmets; strong on streets, slow on roofs.
- S4 Blend: join groups, carry goods, bow.
- S5 Caught: doused, thrown out at the quarter's edge, mission progress kept.

## City (map positions from the first mock-up: blue left, green behind, yellow right, red round the dome)
- W1 Yellow market, dots, low roofs, awnings, stalls. W2 Red courts, diamonds, towers, banners, Red Dome. W3 Blue harbour, waves, masts, cranes, nets, wind. W4 Green gardens, stripes, walls, trellises, glasshouses, nosy neighbours.
- W5 Every colour also carries its pattern on clothes, cloth and roofs.

## Missions
- J1..J10 as briefed; ten jobs, three washing days each, at least three ways in, one needing no colour. If it goes wrong you are never sent back to the start.
- J9 follows the six-panel storyboard: read the city, fit in, turn red, mix purple, walk in, get out in the rain.
- J10 every delivered letter brings a quarter's people into the square, out of their colours.

## Hub, rewards, modes
- H1 Attic laundry: vats (starting colour), wall map (job), timetable (day), learned mixes hanging on the wall, Oda.
- H2 Flask, line hook, rain wax. Per job: best time, never seen changing, all routes.
- H3 Story, Replay with day choice, Time Trial with ghost, practice yard; three difficulties.

## Presentation
- P1 Target look is *Turncoat, made realistic*: worn plaster over brick, varied clay tiles, louvred shutters, stone cornices, cobbles, vines, distance haze, sun matching the sky. Colours stay legible in shade and rain. No hooded-assassin imagery.
- P2 HUD: navy (#10264d) rounded panels, cream text; place and objective top left; Wanted and dye/wet meter top right; prompts bottom centre; callouts with leader lines and a dot, red (#c8202f) for danger, yellow (#ffb81f) for goals.
- P3 Dye soaks *up* the coat from the tails with a ragged edge; tails stream; hands and feet connect.
- P4 Weaknesses the artifact itself lists, to avoid: board-like cloth, ball leaves, bead droplets, waxy skin, hovering helmets, no outfit cue besides colour.
- P5 Original score that layers with speed and suspicion, one instrument per quarter.
- P6 Patterns, subtitles, text scaling, colour-blind checks, hold/toggle, reduced shake, timing assists.

## Edge cases
E1 two cloths; E2 changing mid-sight; E3 expiry in a sealed room; E4 a needed sheet cut; E5 stuck NPCs; E6 quitting mid-mission; E7 controller loss; E8 corrupt saves.
